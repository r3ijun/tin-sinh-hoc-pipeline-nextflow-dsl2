#!/usr/bin/env bash
set -euo pipefail

# Reproducible runner for Linux / WSL2 / macOS
# Usage: bash scripts/run_local.sh [docker|singularity|conda|local] [outdir]

ENGINE="${1:-docker}"
OUTDIR="${2:-results}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

echo "============================================================"
echo "  bioinfo-germline-nf | Reproducible Runner (${ENGINE})"
echo "============================================================"
echo "Project root : ${PROJECT_ROOT}"
echo "Profile      : test,${ENGINE}"
echo "Output dir   : ${OUTDIR}"

cd "${PROJECT_ROOT}"

nextflow run main.nf \
    -profile "test,${ENGINE}" \
    --outdir "${OUTDIR}" \
    -resume

echo "[Verification] Running automated output checks..."
python3 tests/verify_outputs.py \
    --outdir "${OUTDIR}" \
    --samplesheet assets/samplesheet_test.csv

echo "============================================================"
echo "  DONE! Open ${OUTDIR}/multiqc/multiqc_report.html"
echo "============================================================"
