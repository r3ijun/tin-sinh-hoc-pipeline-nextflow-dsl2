#!/usr/bin/env python3
"""
Automated Verification Suite for bioinfo-germline-nf.
Validates presence, non-emptiness, and structural integrity of all pipeline outputs
across all test samples, plus MultiQC, software versions, and SHA-256 provenance.
"""

import argparse
import csv
import gzip
import json
import sys
from pathlib import Path
import yaml


def check_file_nonempty(path: Path, label: str, errors: list):
    if not path.exists():
        errors.append(f"[MISSING] {label}: {path}")
        return False
    if path.stat().st_size == 0:
        errors.append(f"[EMPTY]   {label}: {path}")
        return False
    return True


def count_vcf_records(vcf_gz: Path) -> tuple[int, int, bool]:
    """Return (total_records, pass_records, has_ann_header)."""
    total = 0
    passed = 0
    has_ann = False
    with gzip.open(vcf_gz, "rt", encoding="utf-8", errors="replace") as fh:
        for line in fh:
            if line.startswith("##"):
                if "ID=ANN" in line:
                    has_ann = True
                continue
            if line.startswith("#CHROM"):
                continue
            if not line.strip():
                continue
            total += 1
            cols = line.split("\t")
            if len(cols) >= 7 and cols[6] == "PASS":
                passed += 1
    return total, passed, has_ann


def main():
    parser = argparse.ArgumentParser(description="Verify bioinfo-germline-nf pipeline outputs")
    parser.add_argument("--outdir", required=True, help="Pipeline output directory")
    parser.add_argument("--samplesheet", required=True, help="Input samplesheet CSV")
    args = parser.parse_args()

    outdir = Path(args.outdir)
    samples = []
    with open(args.samplesheet, "r", encoding="utf-8") as fh:
        reader = csv.DictReader(fh)
        for row in reader:
            samples.append(row["sample"].strip())

    errors = []
    checks_passed = 0

    print(f"=== Verifying outputs in {outdir} for {len(samples)} sample(s): {', '.join(samples)} ===")

    # 1. Reference & checksums
    ref_checks = [
        (outdir / "reference" / "reference.fasta", "Reference FASTA"),
        (outdir / "reference" / "reference.fasta.fai", "Reference FAI index"),
        (outdir / "reference" / "reference.dict", "GATK Sequence Dictionary"),
        (outdir / "reference" / "reference_checksums.sha256", "Reference SHA-256"),
    ]
    for path, label in ref_checks:
        if check_file_nonempty(path, label, errors):
            checks_passed += 1

    # 2. Per-sample checks
    for s in samples:
        sample_files = [
            (outdir / "fastq" / f"{s}.fastq.sha256", f"{s} FASTQ SHA-256"),
            (outdir / "qc" / "fastqc_raw" / f"{s}_raw_R1_fastqc.zip", f"{s} FastQC raw R1"),
            (outdir / "qc" / "fastqc_raw" / f"{s}_raw_R2_fastqc.zip", f"{s} FastQC raw R2"),
            (outdir / "qc" / "fastp" / f"{s}.fastp.json", f"{s} fastp JSON"),
            (outdir / "qc" / "fastp" / f"{s}.fastp.html", f"{s} fastp HTML"),
            (outdir / "qc" / "fastqc_trimmed" / f"{s}_trimmed_R1_fastqc.zip", f"{s} FastQC trimmed R1"),
            (outdir / "qc" / "fastqc_trimmed" / f"{s}_trimmed_R2_fastqc.zip", f"{s} FastQC trimmed R2"),
            (outdir / "alignment" / "sorted" / f"{s}.sorted.bam", f"{s} sorted BAM"),
            (outdir / "alignment" / "sorted" / f"{s}.sorted.bam.bai", f"{s} sorted BAI"),
            (outdir / "alignment" / "markdup" / f"{s}.markdup.bam", f"{s} markdup BAM"),
            (outdir / "alignment" / "markdup" / f"{s}.markdup.bam.bai", f"{s} markdup BAI"),
            (outdir / "alignment" / "markdup" / f"{s}.markdup.metrics.txt", f"{s} markdup metrics"),
            (outdir / "alignment" / "stats" / f"{s}.flagstat", f"{s} samtools flagstat"),
            (outdir / "alignment" / "stats" / f"{s}.stats", f"{s} samtools stats"),
            (outdir / "alignment" / "stats" / f"{s}.idxstats", f"{s} samtools idxstats"),
            (outdir / "alignment" / "stats" / f"{s}.coverage.tsv", f"{s} samtools coverage"),
            (outdir / "variants" / "raw" / f"{s}.raw.vcf.gz", f"{s} raw VCF"),
            (outdir / "variants" / "raw" / f"{s}.raw.vcf.gz.tbi", f"{s} raw VCF index"),
            (outdir / "variants" / "normalized" / f"{s}.norm.vcf.gz", f"{s} normalized VCF"),
            (outdir / "variants" / "filtered" / f"{s}.filtered.vcf.gz", f"{s} filtered VCF"),
            (outdir / "variants" / "filtered" / f"{s}.pass.vcf.gz", f"{s} PASS VCF"),
            (outdir / "variants" / "filtered" / f"{s}.pass.bcftools_stats.txt", f"{s} PASS bcftools stats"),
            (outdir / "annotation" / "snpeff" / f"{s}.annotated.vcf.gz", f"{s} SnpEff annotated VCF"),
            (outdir / "annotation" / "snpeff" / f"{s}.snpEff.html", f"{s} SnpEff HTML"),
            (outdir / "annotation" / "snpeff" / f"{s}.snpEff.csv", f"{s} SnpEff CSV"),
        ]
        for path, label in sample_files:
            if check_file_nonempty(path, label, errors):
                checks_passed += 1

        # Validate VCF structure & SnpEff ANN header
        raw_vcf = outdir / "variants" / "raw" / f"{s}.raw.vcf.gz"
        pass_vcf = outdir / "variants" / "filtered" / f"{s}.pass.vcf.gz"
        ann_vcf = outdir / "annotation" / "snpeff" / f"{s}.annotated.vcf.gz"

        if raw_vcf.exists() and pass_vcf.exists() and ann_vcf.exists():
            raw_n, _, _ = count_vcf_records(raw_vcf)
            pass_n, pass_ok, _ = count_vcf_records(pass_vcf)
            ann_n, _, has_ann = count_vcf_records(ann_vcf)

            if pass_n != pass_ok:
                errors.append(f"[VCF] {s} PASS VCF contains non-PASS records ({pass_ok}/{pass_n}).")
            else:
                checks_passed += 1

            if ann_n != pass_n:
                errors.append(f"[VCF] {s} annotated VCF record count ({ann_n}) != PASS VCF ({pass_n}).")
            else:
                checks_passed += 1

            if not has_ann:
                errors.append(f"[SNPEFF] {s} annotated VCF missing SnpEff INFO/ANN header.")
            else:
                checks_passed += 1

            print(f"  [OK] {s}: raw={raw_n} | pass={pass_n} | annotated={ann_n} | SnpEff ANN header={has_ann}")

    # 3. MultiQC & Pipeline Info / Provenance checks
    report_checks = [
        (outdir / "multiqc" / "multiqc_report.html", "MultiQC HTML report"),
        (outdir / "pipeline_info" / "software_versions.yml", "Software versions YAML"),
        (outdir / "pipeline_info" / "pipeline_provenance.json", "Pipeline provenance JSON"),
        (outdir / "pipeline_info" / "execution_report.html", "Nextflow execution report"),
        (outdir / "pipeline_info" / "execution_timeline.html", "Nextflow timeline"),
        (outdir / "pipeline_info" / "execution_trace.txt", "Nextflow trace"),
    ]
    for path, label in report_checks:
        if check_file_nonempty(path, label, errors):
            checks_passed += 1

    # Verify required tools appear in software_versions.yml
    sv_path = outdir / "pipeline_info" / "software_versions.yml"
    if sv_path.exists():
        sv = yaml.safe_load(sv_path.read_text(encoding="utf-8")) or {}
        found_tools = {t.lower() for proc in sv.values() if isinstance(proc, dict) for t in proc.keys()}
        expected_tools = {"fastqc", "fastp", "bwa", "samtools", "gatk4", "bcftools", "snpeff", "nextflow"}
        missing_tools = expected_tools - found_tools
        if missing_tools:
            errors.append(f"[VERSIONS] Missing tools in software_versions.yml: {sorted(missing_tools)}")
        else:
            checks_passed += 1

    prov_path = outdir / "pipeline_info" / "pipeline_provenance.json"
    if prov_path.exists():
        prov = json.loads(prov_path.read_text(encoding="utf-8"))
        if len(prov.get("input_sha256", {})) < (len(samples) * 2 + 1):
            errors.append("[PROVENANCE] Missing input SHA-256 entries in pipeline_provenance.json")
        else:
            checks_passed += 1

    print(f"\n=== Summary: {checks_passed} checks passed, {len(errors)} error(s) ===")
    if errors:
        for e in errors:
            print(" ", e)
        sys.exit(1)

    print("ALL VERIFICATION CHECKS PASSED!")


if __name__ == "__main__":
    main()
