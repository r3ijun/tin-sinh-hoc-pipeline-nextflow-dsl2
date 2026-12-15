/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    MAIN WORKFLOW: Germline Variant Calling & Functional Annotation (Nextflow DSL2)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { FETCH_REFERENCE        } from '../modules/local/fetch_reference/main'
include { FETCH_FASTQ            } from '../modules/local/fetch_fastq/main'
include { FASTQC as FASTQC_RAW   } from '../modules/local/fastqc/main'
include { FASTP                  } from '../modules/local/fastp/main'
include { FASTQC as FASTQC_TRIM  } from '../modules/local/fastqc/main'
include { BWA_INDEX              } from '../modules/local/bwa_index/main'
include { REFERENCE_PREP         } from '../modules/local/reference_prep/main'
include { BWA_MEM                } from '../modules/local/bwa_mem/main'
include { GATK_MARKDUPLICATES    } from '../modules/local/gatk_markduplicates/main'
include { SAMTOOLS_STATS         } from '../modules/local/samtools_stats/main'
include { GATK_HAPLOTYPECALLER   } from '../modules/local/gatk_haplotypecaller/main'
include { BCFTOOLS_NORM          } from '../modules/local/bcftools_norm/main'
include { GATK_VARIANTFILTRATION } from '../modules/local/gatk_variantfiltration/main'
include { BCFTOOLS_POSTFILTER    } from '../modules/local/bcftools_postfilter/main'
include { SNPEFF_BUILD           } from '../modules/local/snpeff_build/main'
include { SNPEFF_ANN             } from '../modules/local/snpeff_ann/main'
include { SOFTWARE_VERSIONS      } from '../modules/local/software_versions/main'
include { MULTIQC                } from '../modules/local/multiqc/main'
include { BENCHMARK_VCFEVAL      } from '../modules/local/benchmark_vcfeval/main'

workflow GERMLINE_VARIANT_CALLING {

    // Validate mandatory inputs
    if (!params.input) {
        error "ERROR: Missing required parameter --input (CSV samplesheet)."
    }
    if (!params.fasta) {
        error "ERROR: Missing required parameter --fasta (Reference FASTA path or URL)."
    }
    if (params.snpeff_mode == 'build' && !params.gtf) {
        error "ERROR: --snpeff_mode 'build' requires --gtf (gene annotation GTF path or URL)."
    }
    if (params.snpeff_mode == 'cache' && !params.snpeff_cache) {
        error "ERROR: --snpeff_mode 'cache' requires --snpeff_cache."
    }
    if ((params.truth_vcf && !params.truth_bed) || (!params.truth_vcf && params.truth_bed)) {
        error "ERROR: Benchmark requires both --truth_vcf and --truth_bed."
    }

    ch_versions  = Channel.empty()
    ch_checksums = Channel.empty()

    // -------------------------------------------------------------------------
    // STAGE 1: Parse samplesheet & Fetch/Verify Reference + FASTQ data
    // -------------------------------------------------------------------------
    // Đường dẫn FASTQ tương đối được hiểu theo thư mục chứa samplesheet (URL và đường dẫn tuyệt đối giữ nguyên)
    def samplesheet_dir = file(params.input).parent
    def resolve_src = { String src ->
        (src ==~ /^(https?|ftp):\/\/.*/ || src.startsWith('/')) ? src : samplesheet_dir.resolve(src).toString()
    }

    ch_samplesheet = Channel
        .fromPath(params.input, checkIfExists: true)
        .splitCsv(header: true)
        .map { row ->
            def sample_id = row.sample?.trim()
            def fq1       = row.fastq_1?.trim()
            def fq2       = row.fastq_2?.trim()
            if (!sample_id || !fq1 || !fq2) {
                error "ERROR: Invalid samplesheet row (sample, fastq_1, fastq_2 are required): ${row}"
            }
            fq1 = resolve_src(fq1)
            fq2 = resolve_src(fq2)
            def meta = [
                id      : sample_id,
                library : (row.library  ?: "${sample_id}_LIB").trim(),
                platform: (row.platform ?: 'ILLUMINA').trim()
            ]
            tuple(meta, fq1, fq2)
        }

    FETCH_REFERENCE(
        Channel.value(params.fasta),
        Channel.value(params.gtf ?: 'NO_GTF')
    )
    ch_versions  = ch_versions.mix(FETCH_REFERENCE.out.versions)
    ch_checksums = ch_checksums.mix(FETCH_REFERENCE.out.checksums)

    FETCH_FASTQ(ch_samplesheet)
    ch_versions  = ch_versions.mix(FETCH_FASTQ.out.versions.first())
    ch_checksums = ch_checksums.mix(FETCH_FASTQ.out.checksums)

    // -------------------------------------------------------------------------
    // STAGE 2: Quality Control & Preprocessing (FastQC + fastp)
    // -------------------------------------------------------------------------
    FASTQC_RAW(FETCH_FASTQ.out.reads, 'raw')
    ch_versions = ch_versions.mix(FASTQC_RAW.out.versions.first())

    FASTP(FETCH_FASTQ.out.reads)
    ch_versions = ch_versions.mix(FASTP.out.versions.first())

    FASTQC_TRIM(FASTP.out.reads, 'trimmed')
    ch_versions = ch_versions.mix(FASTQC_TRIM.out.versions.first())

    // -------------------------------------------------------------------------
    // STAGE 3: Reference Indexing & Alignment (BWA-MEM + Samtools + MarkDuplicates)
    // -------------------------------------------------------------------------
    BWA_INDEX(FETCH_REFERENCE.out.fasta)
    ch_versions = ch_versions.mix(BWA_INDEX.out.versions)

    REFERENCE_PREP(FETCH_REFERENCE.out.fasta)
    ch_versions = ch_versions.mix(REFERENCE_PREP.out.versions)

    BWA_MEM(
        FASTP.out.reads,
        BWA_INDEX.out.index
    )
    ch_versions = ch_versions.mix(BWA_MEM.out.versions.first())

    if (!params.skip_markduplicates) {
        GATK_MARKDUPLICATES(BWA_MEM.out.bam)
        ch_final_bam       = GATK_MARKDUPLICATES.out.bam
        ch_markdup_metrics = GATK_MARKDUPLICATES.out.metrics.map { it[1] }
        ch_versions        = ch_versions.mix(GATK_MARKDUPLICATES.out.versions.first())
    } else {
        ch_final_bam       = BWA_MEM.out.bam
        ch_markdup_metrics = Channel.empty()
    }

    SAMTOOLS_STATS(
        ch_final_bam,
        FETCH_REFERENCE.out.fasta
    )
    ch_versions = ch_versions.mix(SAMTOOLS_STATS.out.versions.first())

    // -------------------------------------------------------------------------
    // STAGE 4: Germline Variant Calling (GATK HaplotypeCaller)
    // -------------------------------------------------------------------------
    ch_intervals = params.intervals
        ? Channel.value(file(params.intervals, checkIfExists: true))
        : Channel.value([])

    GATK_HAPLOTYPECALLER(
        ch_final_bam,
        REFERENCE_PREP.out.ref_bundle,
        ch_intervals
    )
    ch_versions = ch_versions.mix(GATK_HAPLOTYPECALLER.out.versions.first())

    // -------------------------------------------------------------------------
    // STAGE 5: VCF Normalization & Hard Filtering (bcftools + GATK)
    // -------------------------------------------------------------------------
    BCFTOOLS_NORM(
        GATK_HAPLOTYPECALLER.out.vcf,
        REFERENCE_PREP.out.ref_bundle
    )
    ch_versions = ch_versions.mix(BCFTOOLS_NORM.out.versions.first())

    GATK_VARIANTFILTRATION(
        BCFTOOLS_NORM.out.vcf,
        REFERENCE_PREP.out.ref_bundle
    )
    ch_versions = ch_versions.mix(GATK_VARIANTFILTRATION.out.versions.first())

    BCFTOOLS_POSTFILTER(
        GATK_VARIANTFILTRATION.out.vcf,
        REFERENCE_PREP.out.ref_bundle
    )
    ch_versions = ch_versions.mix(BCFTOOLS_POSTFILTER.out.versions.first())

    // -------------------------------------------------------------------------
    // STAGE 6: Functional Variant Annotation (SnpEff)
    // -------------------------------------------------------------------------
    if (params.snpeff_mode == 'build') {
        SNPEFF_BUILD(
            FETCH_REFERENCE.out.fasta,
            FETCH_REFERENCE.out.gtf,
            params.snpeff_db
        )
        ch_snpeff_db = SNPEFF_BUILD.out.db
        ch_versions  = ch_versions.mix(SNPEFF_BUILD.out.versions)
    } else if (params.snpeff_mode == 'cache') {
        ch_snpeff_db = Channel.value(file(params.snpeff_cache, checkIfExists: true))
    } else {
        ch_snpeff_db = Channel.value([])
    }

    SNPEFF_ANN(
        BCFTOOLS_POSTFILTER.out.pass_vcf,
        ch_snpeff_db,
        params.snpeff_db,
        params.snpeff_mode
    )
    ch_versions = ch_versions.mix(SNPEFF_ANN.out.versions.first())

    // -------------------------------------------------------------------------
    // STAGE 6b (tùy chọn): Đánh giá độ chính xác so với bộ chuẩn vàng (rtg vcfeval)
    //   Chạy khi có --truth_vcf và --truth_bed (ví dụ profile `giab`), cho 2 mức:
    //   'all' = VCF đã chuẩn hóa trước lọc cứng, 'pass' = chỉ bản ghi PASS sau lọc.
    // -------------------------------------------------------------------------
    ch_benchmark_mqc = Channel.empty()
    if (params.truth_vcf) {
        ch_truth = Channel.value([
            file(params.truth_vcf, checkIfExists: true),
            file("${params.truth_vcf}.tbi", checkIfExists: true)
        ])
        ch_bench_in = BCFTOOLS_NORM.out.vcf.map { meta, vcf, tbi -> tuple(meta, vcf, tbi, 'all') }
            .mix(BCFTOOLS_POSTFILTER.out.pass_vcf.map { meta, vcf, tbi -> tuple(meta, vcf, tbi, 'pass') })

        BENCHMARK_VCFEVAL(
            ch_bench_in,
            FETCH_REFERENCE.out.fasta,
            ch_truth,
            Channel.value(file(params.truth_bed, checkIfExists: true))
        )
        ch_benchmark_mqc = BENCHMARK_VCFEVAL.out.mqc
        ch_versions      = ch_versions.mix(BENCHMARK_VCFEVAL.out.versions.first())
    }

    // -------------------------------------------------------------------------
    // STAGE 7: Software Versions Provenance & MultiQC Aggregation
    // -------------------------------------------------------------------------
    SOFTWARE_VERSIONS(
        ch_versions.collect(),
        ch_checksums.collect(),
        workflow.nextflow.version.toString(),
        workflow.manifest.version.toString(),
        workflow.runName
    )

    ch_multiqc_files = Channel.empty()
        .mix(FASTQC_RAW.out.zip.map { it[1] })
        .mix(FASTP.out.json.map { it[1] })
        .mix(FASTQC_TRIM.out.zip.map { it[1] })
        .mix(ch_markdup_metrics)
        .mix(SAMTOOLS_STATS.out.flagstat.map { it[1] })
        .mix(SAMTOOLS_STATS.out.stats.map { it[1] })
        .mix(SAMTOOLS_STATS.out.idxstats.map { it[1] })
        .mix(BCFTOOLS_POSTFILTER.out.all_stats.map { it[1] })
        .mix(BCFTOOLS_POSTFILTER.out.pass_stats.map { it[1] })
        .mix(SNPEFF_ANN.out.csv.map { it[1] })
        .mix(ch_benchmark_mqc)
        .mix(SOFTWARE_VERSIONS.out.mqc_yml)

    ch_multiqc_config = params.multiqc_config
        ? Channel.value(file(params.multiqc_config, checkIfExists: true))
        : Channel.value([])

    MULTIQC(
        ch_multiqc_files.collect(),
        ch_multiqc_config
    )
}
