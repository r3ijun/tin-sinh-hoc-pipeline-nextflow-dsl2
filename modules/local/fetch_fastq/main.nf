process FETCH_FASTQ {
    tag "$meta.id"
    label 'process_single'

    conda "conda-forge::curl=8.10.1"

    publishDir "${params.outdir}/fastq", mode: params.publish_dir_mode, pattern: "*.sha256"

    input:
    tuple val(meta), val(fastq_1_src), val(fastq_2_src)

    output:
    tuple val(meta), path("${meta.id}_raw_R{1,2}.fastq.gz"), emit: reads
    path "${meta.id}.fastq.sha256",                          emit: checksums
    path "versions.yml",                                     emit: versions

    script:
    def prefix = meta.id
    """
    set -euo pipefail

    fetch_fq() {
        local src="\$1"
        local dest="\$2"
        if [[ "\$src" =~ ^https?:// ]] || [[ "\$src" =~ ^ftp:// ]]; then
            curl -fsSL --retry 3 --retry-delay 2 "\$src" -o "\$dest"
        else
            cp -L "\$src" "\$dest"
        fi
        test -s "\$dest"
        gzip -t "\$dest"
    }

    fetch_fq "${fastq_1_src}" "${prefix}_raw_R1.fastq.gz"
    fetch_fq "${fastq_2_src}" "${prefix}_raw_R2.fastq.gz"

    sha256sum "${prefix}_raw_R1.fastq.gz" "${prefix}_raw_R2.fastq.gz" > "${prefix}.fastq.sha256"

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        curl: \$(curl --version | head -n 1 | awk '{print \$2}')
    END_VERSIONS
    """
}
