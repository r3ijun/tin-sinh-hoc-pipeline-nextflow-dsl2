process FASTP {
    tag "$meta.id"
    label 'process_low'

    conda "bioconda::fastp=0.23.4"

    publishDir "${params.outdir}/qc/fastp", mode: params.publish_dir_mode, pattern: "*.{json,html}"

    input:
    tuple val(meta), path(reads)

    output:
    tuple val(meta), path("${meta.id}_trimmed_R{1,2}.fastq.gz"), emit: reads
    tuple val(meta), path("${meta.id}.fastp.json"),              emit: json
    tuple val(meta), path("${meta.id}.fastp.html"),              emit: html
    path "versions.yml",                                         emit: versions

    script:
    def prefix = meta.id
    """
    set -euo pipefail

    fastp \
        -i ${reads[0]} \
        -I ${reads[1]} \
        -o ${prefix}_trimmed_R1.fastq.gz \
        -O ${prefix}_trimmed_R2.fastq.gz \
        --detect_adapter_for_pe \
        --qualified_quality_phred ${params.fastp_qualified_quality} \
        --length_required ${params.fastp_min_length} \
        --cut_tail \
        --cut_window_size 4 \
        --cut_mean_quality ${params.fastp_qualified_quality} \
        --thread ${task.cpus} \
        --json ${prefix}.fastp.json \
        --html ${prefix}.fastp.html

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        fastp: \$(fastp --version 2>&1 | sed -e "s/fastp //g")
    END_VERSIONS
    """
}
