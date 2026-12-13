#!/usr/bin/env nextflow
nextflow.enable.dsl = 2

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    bioinfo-germline-nf
    End-to-End Germline Variant Calling & Annotation Pipeline (Nextflow DSL2)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { GERMLINE_VARIANT_CALLING } from './workflows/germline_variant_calling'

def helpMessage() {
    log.info """
    ====================================================================================
      bioinfo-germline-nf v${workflow.manifest.version}
      Nextflow DSL2 Germline Variant Calling & Annotation Pipeline
    ====================================================================================
    Usage:
      nextflow run main.nf -profile test,docker --outdir results
      nextflow run main.nf -profile test,local  --outdir results

    Required arguments:
      --input                 Path to CSV samplesheet (columns: sample,fastq_1,fastq_2[,library,platform])
      --fasta                 Reference genome FASTA (local path or HTTP/HTTPS URL)

    Optional arguments:
      --gtf                   Gene annotation GTF (required when --snpeff_mode build)
      --intervals             Optional BED / interval_list file restricting HaplotypeCaller
      --outdir                Output directory [default: ${params.outdir}]
      --ploidy                Sample ploidy for GATK HaplotypeCaller [default: ${params.ploidy}]
      --skip_markduplicates   Skip GATK MarkDuplicates [default: ${params.skip_markduplicates}]
      --snpeff_mode           'build' (FASTA+GTF), 'download', or 'cache' [default: ${params.snpeff_mode}]
      --snpeff_db             SnpEff database name [default: ${params.snpeff_db}]
      --snpeff_cache          Path to pre-built SnpEff cache dir (when --snpeff_mode cache)
      --max_cpus              Max CPUs per process [default: ${params.max_cpus}]
      --max_memory            Max memory per process [default: ${params.max_memory}]

    Profiles:
      test                    3-sample Human GRCh38 chr22 subset from nf-core/test-datasets
      docker                  Run each process in pinned quay.io/biocontainers/* images
      singularity             Run each process in Singularity/Apptainer containers
      conda                   Run each process in per-module Conda environments
      local                   Run using pre-installed environment (e.g., all-in-one Docker runner)
    ====================================================================================
    """.stripIndent()
}

if (params.help) {
    helpMessage()
    exit 0
}

log.info """
====================================================================================
  bioinfo-germline-nf v${workflow.manifest.version}
====================================================================================
  Input samplesheet : ${params.input}
  Reference FASTA   : ${params.fasta}
  Annotation GTF    : ${params.gtf ?: 'N/A'}
  SnpEff mode / DB  : ${params.snpeff_mode} / ${params.snpeff_db}
  Ploidy            : ${params.ploidy}
  MarkDuplicates    : ${!params.skip_markduplicates}
  Output directory  : ${params.outdir}
  Run name          : ${workflow.runName}
  Profile           : ${workflow.profile}
====================================================================================
""".stripIndent()

workflow {
    GERMLINE_VARIANT_CALLING()
}

workflow.onComplete {
    log.info """
    ====================================================================================
      Pipeline completed!
      Status   : ${workflow.success ? 'SUCCESS' : 'FAILED'}
      Duration : ${workflow.duration}
      Outdir   : ${params.outdir}
      MultiQC  : ${params.outdir}/multiqc/multiqc_report.html
      Versions : ${params.outdir}/pipeline_info/software_versions.yml
    ====================================================================================
    """.stripIndent()
}
