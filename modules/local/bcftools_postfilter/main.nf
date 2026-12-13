process BCFTOOLS_POSTFILTER {
    tag "$meta.id"
    label 'process_low'

    conda "bioconda::bcftools=1.20"

    publishDir "${params.outdir}/variants/filtered", mode: params.publish_dir_mode, pattern: "*.{pass.vcf.gz,pass.vcf.gz.tbi,bcftools_stats.txt}"

    input:
    tuple val(meta), path(vcf), path(tbi)
    tuple path(fasta), path(fai), path(dict)

    output:
    tuple val(meta), path("${meta.id}.pass.vcf.gz"), path("${meta.id}.pass.vcf.gz.tbi"), emit: pass_vcf
    tuple val(meta), path("${meta.id}.filtered.bcftools_stats.txt"),                     emit: all_stats
    tuple val(meta), path("${meta.id}.pass.bcftools_stats.txt"),                         emit: pass_stats
    path "versions.yml",                                                                 emit: versions

    script:
    def prefix = meta.id
    """
    set -euo pipefail

    # Extract PASS-only variants
    bcftools view -f PASS -O z -o ${prefix}.pass.vcf.gz ${vcf}
    bcftools index -t ${prefix}.pass.vcf.gz

    # Generate detailed VCF statistics (both all-filtered and PASS-only)
    bcftools stats -F ${fasta} -s - ${vcf} > ${prefix}.filtered.bcftools_stats.txt
    bcftools stats -F ${fasta} -s - ${prefix}.pass.vcf.gz > ${prefix}.pass.bcftools_stats.txt

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        bcftools: "\$(bcftools --version | head -n 1 | sed 's/^bcftools //')"
    END_VERSIONS
    """
}
