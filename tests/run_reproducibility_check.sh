#!/usr/bin/env bash
set -euo pipefail

# Reproducibility Check:
# Executes the pipeline twice independently (clean work dirs, no shared cache)
# and verifies 100% deterministic variant calls and annotations across runs.

PROFILE="${1:-test,local}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${PROJECT_ROOT}"

echo "============================================================"
echo "  Reproducibility Verification (2 Independent Clean Runs)"
echo "============================================================"

rm -rf work_repro_1 work_repro_2 results_repro_1 results_repro_2

echo "[Run 1] Running clean pipeline execution into results_repro_1..."
nextflow run main.nf -profile "${PROFILE}" --outdir results_repro_1 -work-dir work_repro_1

echo "[Run 2] Running independent clean execution into results_repro_2..."
nextflow run main.nf -profile "${PROFILE}" --outdir results_repro_2 -work-dir work_repro_2

echo "[Compare] Comparing normalized, filtered PASS, and SnpEff-annotated VCF records..."
FAIL=0
for vcf1 in results_repro_1/annotation/snpeff/*.annotated.vcf.gz; do
    base=$(basename "${vcf1}")
    vcf2="results_repro_2/annotation/snpeff/${base}"
    # Strip timestamp/command metadata header lines (##) and compare #CHROM + all variant rows
    h1=$(gzip -dc "${vcf1}" | grep -v '^##' | sha256sum | awk '{print $1}')
    h2=$(gzip -dc "${vcf2}" | grep -v '^##' | sha256sum | awk '{print $1}')
    if [ "${h1}" = "${h2}" ]; then
        echo "  [MATCH] ${base} -> SHA-256: ${h1}"
    else
        echo "  [DIFF!] ${base} -> Run1=${h1} vs Run2=${h2}"
        FAIL=1
    fi
done

if [ "${FAIL}" -ne 0 ]; then
    echo "REPRODUCIBILITY CHECK FAILED!"
    exit 1
fi

echo "============================================================"
echo "  REPRODUCIBILITY CHECK PASSED (100% IDENTICAL VARIANTS)!"
echo "============================================================"
