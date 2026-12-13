process GATK_MARKDUPLICATES {
    tag "$meta.id"
    label 'process_low'

    conda "bioconda::gatk4=4.5.0.0"

    publishDir "${params.outdir}/alignment/markdup", mode: params.publish_dir_mode, pattern: "*.{bam,bai,metrics.txt}"

    input:
    tuple val(meta), path(bam), path(bai)

    output:
    tuple val(meta), path("${meta.id}.markdup.bam"), path("${meta.id}.markdup.bam.bai"), emit: bam
    tuple val(meta), path("${meta.id}.markdup.metrics.txt"),                             emit: metrics
    path "versions.yml",                                                                 emit: versions

    script:
    def prefix    = meta.id
    def avail_mem = Math.max(1024, (task.memory ? task.memory.toMega() - 512 : 2048) as int)
    """
    set -euo pipefail

    gatk --java-options "-Xmx${avail_mem}m" MarkDuplicates \
        -I ${bam} \
        -O ${prefix}.markdup.bam \
        -M ${prefix}.markdup.metrics.txt \
        --VALIDATION_STRINGENCY SILENT \
        --CREATE_INDEX true

    # GATK writes <prefix>.markdup.bai; normalize to standard <prefix>.markdup.bam.bai
    if [ -f "${prefix}.markdup.bai" ] && [ ! -f "${prefix}.markdup.bam.bai" ]; then
        mv "${prefix}.markdup.bai" "${prefix}.markdup.bam.bai"
    fi

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        gatk4: \$(gatk --version 2>&1 | grep 'The Genome Analysis Toolkit' | sed 's/.*v//')
    END_VERSIONS
    """
}
