process BWA_MEM {
    tag "$meta.id"
    label 'process_medium'

    conda "bioconda::bwa=0.7.18 bioconda::samtools=1.20"

    publishDir "${params.outdir}/alignment/sorted", mode: params.publish_dir_mode, pattern: "*.sorted.bam*"

    input:
    tuple val(meta), path(reads)
    path bwa_index

    output:
    tuple val(meta), path("${meta.id}.sorted.bam"), path("${meta.id}.sorted.bam.bai"), emit: bam
    path "versions.yml",                                                               emit: versions

    script:
    def prefix   = meta.id
    def platform = meta.platform ?: 'ILLUMINA'
    def library  = meta.library  ?: "${prefix}_LIB"
    def rg       = "@RG\\tID:${prefix}\\tSM:${prefix}\\tPL:${platform}\\tLB:${library}\\tPU:${prefix}.1"
    """
    set -euo pipefail

    INDEX_FASTA=\$(find -L ${bwa_index} -maxdepth 1 -name "*.fasta" -o -name "*.fa" | head -n 1)

    bwa mem \
        -t ${task.cpus} \
        -K 100000000 \
        -Y \
        -R "${rg}" \
        "\${INDEX_FASTA}" \
        ${reads[0]} ${reads[1]} \
    | samtools sort \
        -@ ${task.cpus} \
        -o ${prefix}.sorted.bam \
        -

    samtools index -@ ${task.cpus} ${prefix}.sorted.bam

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        bwa: "\$(bwa 2>&1 | grep -i '^Version:' | sed 's/Version: //g')"
        samtools: "\$(samtools --version | head -n 1 | sed 's/^samtools //')"
    END_VERSIONS
    """
}
