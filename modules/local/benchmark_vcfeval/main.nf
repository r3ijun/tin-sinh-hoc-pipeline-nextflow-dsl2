process BENCHMARK_VCFEVAL {
    tag "${meta.id}:${stage}"
    label 'process_medium'

    conda "bioconda::rtg-tools=3.12.1"

    publishDir "${params.outdir}/benchmark", mode: params.publish_dir_mode,
        pattern: "${meta.id}.${stage}.{benchmark.tsv,vcfeval}"

    input:
    tuple val(meta), path(vcf), path(tbi), val(stage)
    path fasta
    // Bộ chuẩn đặt vào thư mục con để không trùng tên với VCF của mẫu
    tuple path(truth_vcf, stageAs: 'truth/*'), path(truth_tbi, stageAs: 'truth/*')
    path truth_bed, stageAs: 'truth/*'

    output:
    tuple val(meta), path("${meta.id}.${stage}.benchmark.tsv"), emit: tsv
    path "${meta.id}.${stage}.vcfeval",                          emit: vcfeval_dir
    path "${meta.id}.${stage}_benchmark_mqc.tsv",               emit: mqc
    path "versions.yml",                                         emit: versions

    script:
    // stage 'all'  = VCF đã chuẩn hóa, chưa lọc (đánh giá mọi bản ghi)
    // stage 'pass' = VCF sau lọc cứng, chỉ bản ghi PASS
    def prefix      = "${meta.id}.${stage}"
    def all_records = stage == 'all' ? '--all-records' : ''
    def avail_mem   = Math.max(1024, (task.memory ? task.memory.toMega() - 512 : 3072) as int)
    """
    set -euo pipefail
    export RTG_MEM=${avail_mem}m

    rtg format -o reference.sdf ${fasta}

    rtg vcfeval \\
        --baseline ${truth_vcf} \\
        --calls ${vcf} \\
        --evaluation-regions ${truth_bed} \\
        --template reference.sdf \\
        --sample ${params.truth_sample},${meta.id} \\
        --ref-overlap \\
        --threads ${task.cpus} \\
        ${all_records} \\
        --output ${prefix}.vcfeval

    # Đếm theo loại biến thể trên các VCF đầu ra của vcfeval.
    #   tp-baseline + fn : các biến thể của bộ chuẩn  -> Recall
    #   tp (calls)  + fp : các biến thể pipeline gọi  -> Precision
    # SNP: REF và mọi ALT dài 1 nt; INDEL: có ALT khác độ dài REF; còn lại (MNP/phức hợp) -> OTHER.
    count_type() {
        gzip -dc "\$1" | awk -F'\\t' -v want="\$2" '
            /^#/ { next }
            {
                n = split(\$5, alts, ",")
                t = "SNP"
                for (i = 1; i <= n; i++) {
                    if (alts[i] == "*") continue
                    if (length(alts[i]) != length(\$4)) { t = "INDEL"; break }
                    if (length(\$4) != 1) t = "OTHER"
                }
                if (t == want) c++
            }
            END { print c + 0 }'
    }

    D=${prefix}.vcfeval
    printf "sample\\tstage\\ttype\\ttruth_total\\ttp_baseline\\tfn\\ttp_call\\tfp\\tprecision\\trecall\\tf1\\n" > ${prefix}.benchmark.tsv
    for T in SNP INDEL; do
        tpb=\$(count_type \$D/tp-baseline.vcf.gz \$T)
        fn=\$(count_type  \$D/fn.vcf.gz          \$T)
        tpc=\$(count_type \$D/tp.vcf.gz          \$T)
        fp=\$(count_type  \$D/fp.vcf.gz          \$T)
        awk -v s=${meta.id} -v st=${stage} -v t=\$T -v tpb=\$tpb -v fn=\$fn -v tpc=\$tpc -v fp=\$fp 'BEGIN {
            p = (tpc + fp) ? tpc / (tpc + fp) : 0
            r = (tpb + fn) ? tpb / (tpb + fn) : 0
            f = (p + r)    ? 2 * p * r / (p + r) : 0
            printf "%s\\t%s\\t%s\\t%d\\t%d\\t%d\\t%d\\t%d\\t%.4f\\t%.4f\\t%.4f\\n", s, st, t, tpb + fn, tpb, fn, tpc, fp, p, r, f
        }' >> ${prefix}.benchmark.tsv
    done

    # Bảng tùy biến cho MultiQC (mỗi tác vụ góp 2 dòng: SNP và INDEL)
    {
        echo "# id: 'giab_benchmark'"
        echo "# section_name: 'Đánh giá độ chính xác so với GIAB (rtg vcfeval)'"
        echo "# description: 'So khớp haplotype với bộ chuẩn vàng ${params.truth_sample} trong vùng tin cậy cao. all = trước lọc cứng, pass = sau lọc cứng.'"
        echo "# plot_type: 'table'"
        printf "Sample\\tTruth\\tTP\\tFP\\tFN\\tPrecision\\tRecall\\tF1\\n"
        awk -F'\\t' 'NR > 1 { printf "%s · %s · %s\\t%s\\t%s\\t%s\\t%s\\t%s\\t%s\\t%s\\n", \$1, \$2, \$3, \$4, \$5, \$8, \$6, \$9, \$10, \$11 }' ${prefix}.benchmark.tsv
    } > ${prefix}_benchmark_mqc.tsv

    # Bỏ bản sao định dạng SDF (lớn, có thể tạo lại) khỏi thư mục kết quả
    rm -rf reference.sdf

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        rtg-tools: "\$(rtg version | head -n 1 | sed 's/.*RTG Tools //; s/ .*//')"
    END_VERSIONS
    """
}
