process FETCH_REFERENCE {
    tag "reference"
    label 'process_single'

    conda "conda-forge::curl=8.10.1"

    publishDir "${params.outdir}/reference", mode: params.publish_dir_mode, pattern: "*.{fasta,gtf,sha256}"

    input:
    val fasta_source
    val gtf_source

    output:
    path "reference.fasta",            emit: fasta
    path "reference.gtf",              emit: gtf, optional: true
    path "reference_checksums.sha256", emit: checksums
    path "versions.yml",               emit: versions

    script:
    def has_gtf = (gtf_source != null && gtf_source.toString().trim() != '' && gtf_source.toString() != 'NO_GTF')
    """
    set -euo pipefail

    fetch_file() {
        local src="\$1"
        local dest="\$2"
        if [[ "\$src" =~ ^https?:// ]] || [[ "\$src" =~ ^ftp:// ]]; then
            curl -fsSL --retry 3 --retry-delay 2 "\$src" -o "\${dest}.download"
        else
            cp -L "\$src" "\${dest}.download"
        fi

        if [[ "\$src" == *.gz ]]; then
            gzip -dc "\${dest}.download" > "\$dest"
            rm -f "\${dest}.download"
        else
            mv "\${dest}.download" "\$dest"
        fi
    }

    fetch_file "${fasta_source}" "reference.fasta"
    test -s reference.fasta
    sha256sum reference.fasta > reference_checksums.sha256

    if [ "${has_gtf}" = "true" ]; then
        fetch_file "${gtf_source}" "reference.gtf"
        test -s reference.gtf
        sha256sum reference.gtf >> reference_checksums.sha256
    fi

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        curl: \$(curl --version | head -n 1 | awk '{print \$2}')
    END_VERSIONS
    """
}
