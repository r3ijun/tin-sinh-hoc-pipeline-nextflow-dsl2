process FASTQC {
    tag "$meta.id ($stage)"
    label 'process_low'

    conda "bioconda::fastqc=0.12.1"

    publishDir "${params.outdir}/qc/fastqc_${stage}", mode: params.publish_dir_mode, pattern: "*.{html,zip}"

    input:
    tuple val(meta), path(reads)
    val stage

    output:
    tuple val(meta), path("*.html"), emit: html
    tuple val(meta), path("*.zip"),  emit: zip
    path "versions.yml",             emit: versions

    script:
    """
    set -euo pipefail

    fastqc \
        --quiet \
        --threads ${task.cpus} \
        --outdir . \
        ${reads[0]} ${reads[1]}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        fastqc: \$(fastqc --version | sed -e "s/FastQC v//g")
    END_VERSIONS
    """
}
