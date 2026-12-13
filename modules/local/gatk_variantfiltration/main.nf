process GATK_VARIANTFILTRATION {
    tag "$meta.id"
    label 'process_low'

    conda "bioconda::gatk4=4.5.0.0"

    publishDir "${params.outdir}/variants/filtered", mode: params.publish_dir_mode, pattern: "*.filtered.vcf.gz*"

    input:
    tuple val(meta), path(vcf), path(tbi)
    tuple path(fasta), path(fai), path(dict)

    output:
    tuple val(meta), path("${meta.id}.filtered.vcf.gz"), path("${meta.id}.filtered.vcf.gz.tbi"), emit: vcf
    path "versions.yml",                                                                         emit: versions

    script:
    def prefix    = meta.id
    def avail_mem = Math.max(1024, (task.memory ? task.memory.toMega() - 512 : 2048) as int)
    """
    set -euo pipefail

    # 1. Partition into SNPs and non-SNPs (INDEL / MIXED)
    gatk --java-options "-Xmx${avail_mem}m" SelectVariants \
        -R ${fasta} \
        -V ${vcf} \
        --select-type-to-include SNP \
        -O ${prefix}.snps.vcf.gz

    gatk --java-options "-Xmx${avail_mem}m" SelectVariants \
        -R ${fasta} \
        -V ${vcf} \
        --select-type-to-exclude SNP \
        -O ${prefix}.non_snps.vcf.gz

    # 2. GATK Best Practices Hard Filtering for SNPs
    gatk --java-options "-Xmx${avail_mem}m" VariantFiltration \
        -R ${fasta} \
        -V ${prefix}.snps.vcf.gz \
        -O ${prefix}.snps.filtered.vcf.gz \
        --filter-name "LowQD"   --filter-expression "QD < ${params.snp_qd}" \
        --filter-name "LowQual" --filter-expression "QUAL < ${params.min_qual}" \
        --filter-name "HighSOR" --filter-expression "SOR > ${params.snp_sor}" \
        --filter-name "HighFS"  --filter-expression "FS > ${params.snp_fs}" \
        --filter-name "LowMQ"   --filter-expression "MQ < ${params.snp_mq}" \
        --filter-name "LowDP"   --filter-expression "DP < ${params.min_dp}"

    # 3. GATK Best Practices Hard Filtering for INDELs / non-SNPs
    gatk --java-options "-Xmx${avail_mem}m" VariantFiltration \
        -R ${fasta} \
        -V ${prefix}.non_snps.vcf.gz \
        -O ${prefix}.non_snps.filtered.vcf.gz \
        --filter-name "LowQD"   --filter-expression "QD < ${params.indel_qd}" \
        --filter-name "LowQual" --filter-expression "QUAL < ${params.min_qual}" \
        --filter-name "HighFS"  --filter-expression "FS > ${params.indel_fs}" \
        --filter-name "LowDP"   --filter-expression "DP < ${params.min_dp}"

    # 4. Merge filtered SNPs and INDELs back in coordinate order
    gatk --java-options "-Xmx${avail_mem}m" MergeVcfs \
        -I ${prefix}.snps.filtered.vcf.gz \
        -I ${prefix}.non_snps.filtered.vcf.gz \
        -O ${prefix}.filtered.vcf.gz

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        gatk4: \$(gatk --version 2>&1 | grep 'The Genome Analysis Toolkit' | sed 's/.*v//')
    END_VERSIONS
    """
}
