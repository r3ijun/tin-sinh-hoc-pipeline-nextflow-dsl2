process GATK_HAPLOTYPECALLER {
    tag "$meta.id"
    label 'process_medium'

    conda "bioconda::gatk4=4.5.0.0"

    publishDir "${params.outdir}/variants/raw", mode: params.publish_dir_mode, pattern: "*.raw.vcf.gz*"

    input:
    tuple val(meta), path(bam), path(bai)
    tuple path(fasta), path(fai), path(dict)
    path intervals

    output:
    tuple val(meta), path("${meta.id}.raw.vcf.gz"), path("${meta.id}.raw.vcf.gz.tbi"), emit: vcf
    path "versions.yml",                                                               emit: versions

    script:
    def prefix         = meta.id
    def avail_mem      = Math.max(1024, (task.memory ? task.memory.toMega() - 512 : 3072) as int)
    def intervals_arg  = intervals ? "-L ${intervals}" : ""
    """
    set -euo pipefail

    gatk --java-options "-Xmx${avail_mem}m" HaplotypeCaller \
        -R ${fasta} \
        -I ${bam} \
        -O ${prefix}.raw.vcf.gz \
        --sample-ploidy ${params.ploidy} \
        --native-pair-hmm-threads ${task.cpus} \
        ${intervals_arg}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        gatk4: \$(gatk --version 2>&1 | grep 'The Genome Analysis Toolkit' | sed 's/.*v//')
    END_VERSIONS
    """
}
