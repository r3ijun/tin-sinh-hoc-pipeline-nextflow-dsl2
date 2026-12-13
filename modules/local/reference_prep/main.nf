process REFERENCE_PREP {
    tag "${fasta.baseName}"
    label 'process_low'

    conda "bioconda::samtools=1.20 bioconda::gatk4=4.5.0.0"

    publishDir "${params.outdir}/reference", mode: params.publish_dir_mode, pattern: "*.{fai,dict}"

    input:
    path fasta

    output:
    tuple path(fasta), path("${fasta}.fai"), path("${fasta.baseName}.dict"), emit: ref_bundle
    path "versions.yml",                                                     emit: versions

    script:
    def avail_mem = Math.max(1024, (task.memory ? task.memory.toMega() - 512 : 2048) as int)
    """
    set -euo pipefail

    samtools faidx ${fasta}
    gatk --java-options "-Xmx${avail_mem}m" CreateSequenceDictionary \
        -R ${fasta} \
        -O ${fasta.baseName}.dict

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        samtools: "\$(samtools --version | head -n 1 | sed 's/^samtools //')"
        gatk4: "\$(gatk --version 2>&1 | grep 'The Genome Analysis Toolkit' | sed 's/.*v//')"
    END_VERSIONS
    """
}
