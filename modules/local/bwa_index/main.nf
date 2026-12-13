process BWA_INDEX {
    tag "${fasta.baseName}"
    label 'process_low'

    conda "bioconda::bwa=0.7.18"

    publishDir "${params.outdir}/reference/bwa_index", mode: params.publish_dir_mode, pattern: "bwa_index/*"

    input:
    path fasta

    output:
    path "bwa_index",    emit: index
    path "versions.yml", emit: versions

    script:
    """
    set -euo pipefail

    mkdir -p bwa_index
    cp -L ${fasta} bwa_index/${fasta.name}
    bwa index bwa_index/${fasta.name}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        bwa: \$(bwa 2>&1 | grep -i '^Version:' | sed 's/Version: //g')
    END_VERSIONS
    """
}
