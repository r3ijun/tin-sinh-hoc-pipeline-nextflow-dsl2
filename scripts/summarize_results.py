#!/usr/bin/env python3
"""
Extract quantitative QC, alignment, variant calling, and SnpEff annotation metrics
from a completed pipeline output directory for reporting (JSON + Markdown tables).
"""

import argparse
import csv
import gzip
import json
import re
from pathlib import Path
import yaml


def parse_fastp(path: Path) -> dict:
    data = json.loads(path.read_text(encoding="utf-8"))
    before = data["summary"]["before_filtering"]
    after = data["summary"]["after_filtering"]
    return {
        "raw_reads": before["total_reads"],
        "raw_bases": before["total_bases"],
        "raw_q30_pct": round(before["q30_rate"] * 100.0, 2),
        "raw_gc_pct": round(before["gc_content"] * 100.0, 2),
        "trimmed_reads": after["total_reads"],
        "trimmed_bases": after["total_bases"],
        "trimmed_q30_pct": round(after["q30_rate"] * 100.0, 2),
        "reads_retained_pct": round((after["total_reads"] / max(1, before["total_reads"])) * 100.0, 2),
    }


def parse_flagstat(path: Path) -> dict:
    txt = path.read_text(encoding="utf-8")
    res = {"total_alignments": 0, "mapped_reads": 0, "mapped_pct": 0.0, "properly_paired_pct": 0.0, "duplicates": 0}
    for line in txt.splitlines():
        if "in total" in line:
            res["total_alignments"] = int(line.split()[0])
        elif "duplicates" in line and "primary duplicates" not in line:
            res["duplicates"] = int(line.split()[0])
        elif " mapped (" in line and "primary mapped" not in line:
            res["mapped_reads"] = int(line.split()[0])
            m = re.search(r"\(([\d.]+)%", line)
            if m:
                res["mapped_pct"] = float(m.group(1))
        elif "properly paired (" in line:
            m = re.search(r"\(([\d.]+)%", line)
            if m:
                res["properly_paired_pct"] = float(m.group(1))
    return res


def parse_coverage(path: Path) -> dict:
    with open(path, "r", encoding="utf-8") as fh:
        reader = csv.DictReader(fh, delimiter="\t")
        rows = list(reader)
    if not rows:
        return {"contig": "N/A", "coverage_pct": 0.0, "mean_depth": 0.0, "mean_mapq": 0.0}
    r = rows[0]
    return {
        "contig": r["#rname"],
        "length_bp": int(r["endpos"]),
        "numreads": int(r["numreads"]),
        "coverage_pct": round(float(r["coverage"]), 2),
        "mean_depth": round(float(r["meandepth"]), 2),
        "mean_baseq": round(float(r["meanbaseq"]), 2),
        "mean_mapq": round(float(r["meanmapq"]), 2),
    }


def parse_markdup(path: Path) -> dict:
    lines = path.read_text(encoding="utf-8").splitlines()
    for i, line in enumerate(lines):
        if line.startswith("LIBRARY\t"):
            headers = line.split("\t")
            vals = lines[i + 1].split("\t")
            row = dict(zip(headers, vals))
            dup_pct = float(row.get("PERCENT_DUPLICATION", 0) or 0) * 100.0
            return {"dup_pct": round(dup_pct, 2)}
    return {"dup_pct": 0.0}


def parse_bcftools_stats(path: Path) -> dict:
    res = {"records": 0, "snps": 0, "indels": 0, "tstv": "N/A"}
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("SN\t"):
            parts = line.split("\t")
            key = parts[2].strip().rstrip(":")
            val = int(parts[3].strip())
            if key == "number of records":
                res["records"] = val
            elif key == "number of SNPs":
                res["snps"] = val
            elif key == "number of indels":
                res["indels"] = val
        elif line.startswith("TSTV\t"):
            parts = line.split("\t")
            res["tstv"] = parts[4].strip()
    return res


def parse_snpeff_vcf(path: Path) -> dict:
    impacts = {"HIGH": 0, "MODERATE": 0, "LOW": 0, "MODIFIER": 0}
    effects = {}
    genes = set()
    total = 0
    with gzip.open(path, "rt", encoding="utf-8", errors="replace") as fh:
        for line in fh:
            if line.startswith("#") or not line.strip():
                continue
            total += 1
            info = line.split("\t")[7]
            m = re.search(r"ANN=([^;]+)", info)
            if not m:
                continue
            first_ann = m.group(1).split(",")[0].split("|")
            if len(first_ann) >= 4:
                eff = first_ann[1]
                imp = first_ann[2]
                gene = first_ann[3]
                if imp in impacts:
                    impacts[imp] += 1
                effects[eff] = effects.get(eff, 0) + 1
                if gene:
                    genes.add(gene)
    return {
        "annotated_variants": total,
        "impacts": impacts,
        "effects": dict(sorted(effects.items(), key=lambda kv: -kv[1])),
        "genes": sorted(genes),
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--outdir", required=True)
    parser.add_argument("--samplesheet", required=True)
    parser.add_argument("--json-out", required=True)
    args = parser.parse_args()

    outdir = Path(args.outdir)
    samples = []
    with open(args.samplesheet, "r", encoding="utf-8") as fh:
        for row in csv.DictReader(fh):
            samples.append(row["sample"].strip())

    summary = {"samples": {}, "versions": {}, "provenance": {}}
    for s in samples:
        summary["samples"][s] = {
            "fastp": parse_fastp(outdir / "qc" / "fastp" / f"{s}.fastp.json"),
            "flagstat": parse_flagstat(outdir / "alignment" / "stats" / f"{s}.flagstat"),
            "coverage": parse_coverage(outdir / "alignment" / "stats" / f"{s}.coverage.tsv"),
            "markdup": parse_markdup(outdir / "alignment" / "markdup" / f"{s}.markdup.metrics.txt"),
            "vcf_all": parse_bcftools_stats(outdir / "variants" / "filtered" / f"{s}.filtered.bcftools_stats.txt"),
            "vcf_pass": parse_bcftools_stats(outdir / "variants" / "filtered" / f"{s}.pass.bcftools_stats.txt"),
            "snpeff": parse_snpeff_vcf(outdir / "annotation" / "snpeff" / f"{s}.annotated.vcf.gz"),
        }

    sv_path = outdir / "pipeline_info" / "software_versions.yml"
    if sv_path.exists():
        summary["versions"] = yaml.safe_load(sv_path.read_text(encoding="utf-8"))

    prov_path = outdir / "pipeline_info" / "pipeline_provenance.json"
    if prov_path.exists():
        summary["provenance"] = json.loads(prov_path.read_text(encoding="utf-8"))

    Path(args.json_out).write_text(json.dumps(summary, indent=2, ensure_ascii=False), encoding="utf-8")
    print(json.dumps(summary, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
