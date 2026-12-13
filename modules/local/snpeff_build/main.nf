process SNPEFF_BUILD {
    tag "$db_name"
    label 'process_low'

    conda "bioconda::snpeff=5.2"

    publishDir "${params.outdir}/reference/snpeff_db", mode: params.publish_dir_mode, pattern: "snpeff_db"

    input:
    path fasta
    path gtf
    val db_name

    output:
    path "snpeff_db",    emit: db
    path "versions.yml", emit: versions

    script:
    def avail_mem = Math.max(1024, (task.memory ? task.memory.toMega() - 512 : 2048) as int)
    """
    set -euo pipefail

    mkdir -p snpeff_db/data/${db_name}
    cp -L ${fasta} snpeff_db/data/${db_name}/sequences.fa
    cp -L ${gtf}   snpeff_db/data/${db_name}/genes.gtf

    cat <<-END_CONF > snpeff_db/snpEff.config
    data.dir = ./data
    ${db_name}.genome : ${db_name}
    END_CONF

    snpEff -Xmx${avail_mem}m build \
        -gtf22 \
        -noCheckCds \
        -noCheckProtein \
        -c snpeff_db/snpEff.config \
        -v ${db_name}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        snpeff: "\$(snpEff -version 2>&1 | head -n 1 | awk '{print \$2}')"
    END_VERSIONS
    """
}
