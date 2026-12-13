process SAMTOOLS_STATS {
    tag "$meta.id"
    label 'process_low'

    conda "bioconda::samtools=1.20"

    publishDir "${params.outdir}/alignment/stats", mode: params.publish_dir_mode, pattern: "*.{flagstat,stats,idxstats,coverage.tsv}"

    input:
    tuple val(meta), path(bam), path(bai)
    path fasta

    output:
    tuple val(meta), path("${meta.id}.flagstat"),     emit: flagstat
    tuple val(meta), path("${meta.id}.stats"),        emit: stats
    tuple val(meta), path("${meta.id}.idxstats"),     emit: idxstats
    tuple val(meta), path("${meta.id}.coverage.tsv"), emit: coverage
    path "versions.yml",                              emit: versions

    script:
    def prefix = meta.id
    """
    set -euo pipefail

    samtools flagstat -@ ${task.cpus} ${bam} > ${prefix}.flagstat
    samtools stats    -@ ${task.cpus} --reference ${fasta} ${bam} > ${prefix}.stats
    samtools idxstats ${bam} > ${prefix}.idxstats
    samtools coverage ${bam} > ${prefix}.coverage.tsv

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        samtools: "\$(samtools --version | head -n 1 | sed 's/^samtools //')"
    END_VERSIONS
    """
}
