process BCFTOOLS_NORM {
    tag "$meta.id"
    label 'process_low'

    conda "bioconda::bcftools=1.20"

    publishDir "${params.outdir}/variants/normalized", mode: params.publish_dir_mode, pattern: "*.norm.vcf.gz*"

    input:
    tuple val(meta), path(vcf), path(tbi)
    tuple path(fasta), path(fai), path(dict)

    output:
    tuple val(meta), path("${meta.id}.norm.vcf.gz"), path("${meta.id}.norm.vcf.gz.tbi"), emit: vcf
    path "versions.yml",                                                                 emit: versions

    script:
    def prefix = meta.id
    """
    set -euo pipefail

    bcftools norm \
        -m -any \
        -f ${fasta} \
        -c w \
        -O z \
        -o ${prefix}.norm.vcf.gz \
        ${vcf}

    bcftools index -t ${prefix}.norm.vcf.gz

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        bcftools: "\$(bcftools --version | head -n 1 | sed 's/^bcftools //')"
    END_VERSIONS
    """
}
