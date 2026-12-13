#!/usr/bin/env bash
# =============================================================================
#  Chuẩn bị bộ dữ liệu thật quy mô lớn hơn cho profile `giab`:
#    - Mẫu NA12878 (GIAB HG001), WGS Illumina NovaSeq ~30x của dự án 1000 Genomes
#      (NYGC 2020), trích riêng một vùng chr20 trực tiếp từ CRAM công khai trên EBI.
#    - Hệ gen tham chiếu: toàn bộ chr20 GRCh38 (UCSC hg38).
#    - Chú giải: GENCODE v44 basic, lọc riêng chr20 (cho SnpEff build).
#    - Bộ chuẩn vàng: GIAB HG001 NISTv4.2.1 (GRCh38) cắt theo vùng đánh giá.
#
#  Chạy trong image của dự án (đã có curl, samtools, bcftools, tabix, python3):
#    docker run --rm -v "<repo>:/workspace" -w /workspace germline-nf-runner:1.0.0 \
#        bash scripts/prepare_giab_chr20.sh
#  Tham số qua biến môi trường: GIAB_START, GIAB_END (mặc định chr20:10,000,001-15,000,000),
#  GIAB_OUTDIR (mặc định data/giab), GIAB_THREADS (mặc định 8).
# =============================================================================
set -euo pipefail

CHROM="chr20"
START="${GIAB_START:-10000001}"          # 1-based, bao gồm
END="${GIAB_END:-15000000}"              # 1-based, bao gồm
OUTDIR="${GIAB_OUTDIR:-data/giab}"
THREADS="${GIAB_THREADS:-8}"
EDGE=2000                                # bỏ 2 kb mỗi đầu vùng khi đánh giá (độ phủ hụt ở mép)
SAMPLE="NA12878"

URL_FASTA="https://hgdownload.soe.ucsc.edu/goldenPath/hg38/chromosomes/chr20.fa.gz"
URL_GTF="https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_44/gencode.v44.basic.annotation.gtf.gz"
URL_CRAM="http://ftp.sra.ebi.ac.uk/vol1/run/ERR323/ERR3239334/NA12878.final.cram"
GIAB_BASE="https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/release/NA12878_HG001/NISTv4.2.1/GRCh38"
URL_TRUTH_VCF="${GIAB_BASE}/HG001_GRCh38_1_22_v4.2.1_benchmark.vcf.gz"
URL_TRUTH_BED="${GIAB_BASE}/HG001_GRCh38_1_22_v4.2.1_benchmark.bed"
# MD5 của chr20 trong header CRAM (@SQ M5) - đảm bảo tham chiếu khớp đúng bản dùng để nén CRAM
CHR20_MD5="b18e6c531b0bd70e949a7fc20859cb01"

REGION="${CHROM}:${START}-${END}"
mkdir -p "${OUTDIR}"
OUTDIR="$(cd "${OUTDIR}" && pwd)"
TMP="${OUTDIR}/.tmp"
mkdir -p "${TMP}"
log() { echo "[$(date +%H:%M:%S)] $*"; }

fetch() {  # fetch <url> <dest>: bỏ qua nếu đã có; tải tiếp từ .part nếu lần trước bị ngắt
    if [ ! -s "$2" ]; then
        curl -fsSL --retry 10 --retry-delay 5 --retry-all-errors -C - -o "$2.part" "$1"
        mv "$2.part" "$2"
    fi
}

# --- 1. Tham chiếu chr20 ------------------------------------------------------
log "1/5 Tham chiếu ${CHROM} (UCSC hg38)"
if [ ! -s "${OUTDIR}/chr20.fa" ]; then
    fetch "${URL_FASTA}" "${TMP}/chr20.fa.gz"
    gzip -dc "${TMP}/chr20.fa.gz" > "${OUTDIR}/chr20.fa"
fi
samtools faidx "${OUTDIR}/chr20.fa"
md5=$(samtools dict "${OUTDIR}/chr20.fa" | grep -o 'M5:[0-9a-f]*' | cut -d: -f2)
if [ "${md5}" != "${CHR20_MD5}" ]; then
    echo "LỖI: MD5 chr20 (${md5}) khác bản tham chiếu của CRAM (${CHR20_MD5})" >&2
    exit 1
fi
log "    MD5 chr20 khớp header CRAM: ${md5}"

# --- 2. Chú giải GENCODE chr20 + vùng tin cậy GIAB (tải song song với bước 3) ---
log "2/5 GENCODE v44 basic (chỉ ${CHROM}) và BED vùng tin cậy GIAB — tải nền"
(
    if [ ! -s "${OUTDIR}/chr20.gencode.v44.basic.gtf" ]; then
        fetch "${URL_GTF}" "${TMP}/gencode.gtf.gz"
        gzip -dc "${TMP}/gencode.gtf.gz" | awk -F'\t' '/^#/ || $1=="chr20"' > "${OUTDIR}/chr20.gencode.v44.basic.gtf.part"
        mv "${OUTDIR}/chr20.gencode.v44.basic.gtf.part" "${OUTDIR}/chr20.gencode.v44.basic.gtf"
    fi
    fetch "${URL_TRUTH_BED}" "${TMP}/giab_highconf.bed"
    log "    (nền) GENCODE + BED GIAB xong"
) &
BG_PID=$!

# --- 3. Đọc NA12878 trong vùng, trích từ CRAM ---------------------------------
log "3/5 Trích đọc ${SAMPLE} vùng ${REGION} từ CRAM 1000 Genomes (qua mạng, mất vài phút)"
R1="${OUTDIR}/${SAMPLE}_chr20_${START}_${END}_R1.fastq.gz"
R2="${OUTDIR}/${SAMPLE}_chr20_${START}_${END}_R2.fastq.gz"
if [ ! -s "${R1}" ] || [ ! -s "${R2}" ]; then
    # Chỉ lấy bản ghi chính (bỏ secondary/supplementary); cờ duplicate của CRAM được giữ
    # nguyên ở đây vì samtools fastq vẫn xuất các đọc đó - pipeline sẽ tự đánh dấu lại.
    # chạy trong ${TMP}: samtools/htslib tải chỉ mục .crai của CRAM từ xa về thư mục hiện hành
    (cd "${TMP}" && samtools view -@ "${THREADS}" -T "${OUTDIR}/chr20.fa" -b -F 0x900 \
        -o "${TMP}/region.bam" "${URL_CRAM}" "${REGION}")
    # Gom cặp theo tên đọc rồi xuất FASTQ cặp; đọc có mate nằm ngoài vùng bị bỏ.
    samtools collate -@ "${THREADS}" -u -O "${TMP}/region.bam" "${TMP}/collate" \
        | samtools fastq -@ "${THREADS}" -n -c 6 \
            -1 "${TMP}/R1.fastq.gz" -2 "${TMP}/R2.fastq.gz" -0 /dev/null -s /dev/null -
    # (samtools fastq chỉ nén gzip khi tên file kết thúc bằng .gz, nên ghi tạm vào .tmp rồi mới đổi tên)
    gzip -t "${TMP}/R1.fastq.gz" && gzip -t "${TMP}/R2.fastq.gz"
    mv "${TMP}/R1.fastq.gz" "${R1}"; mv "${TMP}/R2.fastq.gz" "${R2}"
    rm -f "${TMP}/region.bam"
fi
log "    Chờ phần tải nền (GENCODE, BED GIAB)..."
wait "${BG_PID}" || { echo "LỖI: tải GENCODE/BED GIAB thất bại" >&2; exit 1; }

# --- 4. Bộ chuẩn vàng GIAB cắt theo vùng --------------------------------------
log "4/5 GIAB HG001 NISTv4.2.1: truth VCF + vùng tin cậy cao trong ${REGION}"
EV_START=$((START + EDGE)); EV_END=$((END - EDGE))
# Vùng đánh giá (BED, 0-based) = giao của vùng tin cậy GIAB với [EV_START, EV_END]
awk -v c="${CHROM}" -v s="$((EV_START - 1))" -v e="${EV_END}" 'BEGIN{OFS="\t"}
    $1==c && $3>s && $2<e { a=($2>s)?$2:s; b=($3<e)?$3:e; if (b>a) print $1,a,b }' \
    "${TMP}/giab_highconf.bed" > "${OUTDIR}/truth_HG001_highconf_region.bed"
(cd "${TMP}" && bcftools view -r "${CHROM}:${START}-${END}" -Oz -o "${OUTDIR}/truth_HG001_region.vcf.gz" "${URL_TRUTH_VCF}")
tabix -f -p vcf "${OUTDIR}/truth_HG001_region.vcf.gz"

# Vùng gọi biến thể cho HaplotypeCaller (-L): toàn bộ vùng đã trích
printf "%s\t%d\t%d\n" "${CHROM}" "$((START - 1))" "${END}" > "${OUTDIR}/calling_region.bed"

# --- 5. Samplesheet + thông tin nguồn gốc --------------------------------------
log "5/5 Samplesheet và dataset_info.json"
printf "sample,fastq_1,fastq_2,library,platform\n%s,%s,%s,%s,ILLUMINA\n" \
    "${SAMPLE}" "$(basename "${R1}")" "$(basename "${R2}")" "${SAMPLE}_NYGC_PCRfree" \
    > "${OUTDIR}/samplesheet_giab.csv"

python3 - "${OUTDIR}" "${REGION}" "${EV_START}" "${EV_END}" <<'PY'
import gzip, hashlib, json, sys, pathlib
out, region, ev_s, ev_e = pathlib.Path(sys.argv[1]), sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
def sha(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""): h.update(b)
    return h.hexdigest()
def nreads(p):
    with gzip.open(p, "rt") as f: return sum(1 for _ in f) // 4
r1 = sorted(out.glob("*_R1.fastq.gz"))[0]; r2 = sorted(out.glob("*_R2.fastq.gz"))[0]
bed = [l.split("\t") for l in (out / "truth_HG001_highconf_region.bed").read_text().splitlines()]
truth = 0
with gzip.open(out / "truth_HG001_region.vcf.gz", "rt") as f:
    truth = sum(1 for l in f if not l.startswith("#"))
info = {
    "sample": "NA12878 (GIAB HG001)",
    "source_reads": "1000 Genomes high-coverage (NYGC), ERR3239334 NA12878.final.cram, Illumina NovaSeq 2x150, ~30x",
    "region": region,
    "evaluation_window": f"chr20:{ev_s}-{ev_e}",
    "read_pairs": nreads(r1),
    "reference": "UCSC hg38 chr20 (GRCh38), MD5 b18e6c531b0bd70e949a7fc20859cb01",
    "annotation": "GENCODE v44 basic annotation (chr20)",
    "truth_set": "GIAB HG001 NISTv4.2.1 GRCh38 benchmark",
    "truth_records_in_region": truth,
    "highconf_bp_in_window": sum(int(e) - int(s) for _, s, e in bed),
    "sha256": {p.name: sha(p) for p in [r1, r2, out / "chr20.fa", out / "chr20.gencode.v44.basic.gtf",
                                         out / "truth_HG001_region.vcf.gz", out / "truth_HG001_highconf_region.bed"]},
}
(out / "dataset_info.json").write_text(json.dumps(info, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
print(json.dumps({k: v for k, v in info.items() if k != "sha256"}, indent=2, ensure_ascii=False))
PY

rm -rf "${TMP}"
log "XONG. Chạy pipeline: nextflow run main.nf -profile giab,local --outdir results_giab"
