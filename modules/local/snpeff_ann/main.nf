process SNPEFF_ANN {
    tag "$meta.id"
    label 'process_low'

    conda "bioconda::snpeff=5.2 bioconda::htslib=1.20"

    publishDir "${params.outdir}/annotation/snpeff", mode: params.publish_dir_mode, pattern: "*.{annotated.vcf.gz,annotated.vcf.gz.tbi,snpEff.html,snpEff.csv,snpEff.genes.txt}"

    input:
    tuple val(meta), path(vcf), path(tbi)
    path snpeff_db
    val db_name
    val snpeff_mode

    output:
    tuple val(meta), path("${meta.id}.annotated.vcf.gz"),     emit: vcf
    tuple val(meta), path("${meta.id}.annotated.vcf.gz.tbi"), emit: tbi, optional: true
    tuple val(meta), path("${meta.id}.snpEff.html"),          emit: html
    tuple val(meta), path("${meta.id}.snpEff.csv"),           emit: csv
    tuple val(meta), path("${meta.id}.snpEff.genes.txt"),     emit: genes, optional: true
    path "versions.yml",                                      emit: versions

    script:
    def prefix    = meta.id
    def avail_mem = Math.max(1024, (task.memory ? task.memory.toMega() - 512 : 2048) as int)
    def db_args   = (snpeff_mode == 'download')
        ? "-download"
        : "-c ${snpeff_db}/snpEff.config -dataDir \$(realpath ${snpeff_db}/data)"
    """
    set -euo pipefail

    snpEff -Xmx${avail_mem}m ann \
        ${db_args} \
        -csvStats ${prefix}.snpEff.csv \
        -stats ${prefix}.snpEff.html \
        ${db_name} \
        ${vcf} \
        > ${prefix}.annotated.vcf

    if command -v bgzip >/dev/null 2>&1; then
        bgzip -c ${prefix}.annotated.vcf > ${prefix}.annotated.vcf.gz
        tabix -p vcf ${prefix}.annotated.vcf.gz
    else
        gzip -c ${prefix}.annotated.vcf > ${prefix}.annotated.vcf.gz
    fi
    rm -f ${prefix}.annotated.vcf

    # Normalize genes file name if SnpEff created .snpEff.genes.txt
    if [ -f "${prefix}.snpEff.csv.genes.txt" ]; then
        mv "${prefix}.snpEff.csv.genes.txt" "${prefix}.snpEff.genes.txt"
    fi

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        snpeff: "\$(snpEff -version 2>&1 | head -n 1 | awk '{print \$2}')"
    END_VERSIONS
    """
}
