process MULTIQC {
    tag "multiqc"
    label 'process_single'

    conda "bioconda::multiqc=1.25.1"

    publishDir "${params.outdir}/multiqc", mode: params.publish_dir_mode, pattern: "multiqc_*"

    input:
    path multiqc_files, stageAs: "?/*"
    path multiqc_config

    output:
    path "multiqc_report.html", emit: report
    path "multiqc_report_data", emit: data
    path "versions.yml",        emit: versions

    script:
    def config_arg = multiqc_config ? "--config ${multiqc_config}" : ""
    """
    set -euo pipefail

    multiqc \
        --force \
        ${config_arg} \
        --title "${params.multiqc_title}" \
        --filename multiqc_report.html \
        .

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        multiqc: \$(multiqc --version | sed -e "s/multiqc, version //g")
    END_VERSIONS
    """
}
