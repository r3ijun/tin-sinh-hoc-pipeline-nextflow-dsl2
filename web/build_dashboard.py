#!/usr/bin/env python3
"""
Sinh dashboard web tĩnh từ thư mục kết quả của pipeline.

    python web/build_dashboard.py --outdir results_giab \
        [--dataset-info data/giab/dataset_info.json] \
        [--intervals data/giab/calling_region.bed] \
        [--truth-vcf data/giab/truth_HG001_region.vcf.gz]

Kết quả: <outdir>/dashboard/index.html (+ vài file phụ cho trình duyệt gen IGV).
Mở bằng:  python web/serve.py --outdir <outdir>
(máy chủ hỗ trợ HTTP Range để IGV đọc BAM/VCF theo vùng).

Chỉ dùng thư viện chuẩn của Python (>= 3.8).
"""

import argparse
import csv
import gzip
import json
import re
import shutil
import sys
from datetime import datetime, timezone
from html import escape as html_escape
from pathlib import Path

HERE = Path(__file__).resolve().parent
IMPACTS = ["HIGH", "MODERATE", "LOW", "MODIFIER"]


# --------------------------------------------------------------------------- parsers
def read_json(path):
    return json.loads(Path(path).read_text(encoding="utf-8")) if path and Path(path).exists() else None


def parse_fastp(path):
    d = read_json(path)
    if not d:
        return None
    b, a = d["summary"]["before_filtering"], d["summary"]["after_filtering"]
    return {
        "raw_reads": b["total_reads"],
        "raw_bases": b["total_bases"],
        "raw_q30": round(b["q30_rate"] * 100, 2),
        "gc": round(b["gc_content"] * 100, 2),
        "trim_reads": a["total_reads"],
        "trim_q30": round(a["q30_rate"] * 100, 2),
        "retained": round(a["total_reads"] / max(1, b["total_reads"]) * 100, 2),
        "read_len": round(a.get("read1_mean_length", 0)),
    }


def parse_flagstat(path):
    if not path.exists():
        return None
    res = {"mapped_pct": 0.0, "paired_pct": 0.0}
    for line in path.read_text(encoding="utf-8").splitlines():
        m = re.search(r"\(([\d.]+)%", line)
        if " mapped (" in line and "primary mapped" not in line and m:
            res["mapped_pct"] = float(m.group(1))
        elif "properly paired (" in line and m:
            res["paired_pct"] = float(m.group(1))
    return res


def parse_samtools_stats(path):
    res = {}
    if path.exists():
        for line in path.read_text(encoding="utf-8").splitlines():
            if line.startswith("SN\t"):
                p = line.split("\t")
                res[p[1].rstrip(":")] = p[2]
    return res


def parse_markdup(path):
    if not path.exists():
        return None
    lines = path.read_text(encoding="utf-8").splitlines()
    for i, line in enumerate(lines):
        if line.startswith("LIBRARY\t") and i + 1 < len(lines):
            row = dict(zip(line.split("\t"), lines[i + 1].split("\t")))
            return round(float(row.get("PERCENT_DUPLICATION") or 0) * 100, 2)
    return None


def parse_coverage(path):
    if not path.exists():
        return None
    with open(path, encoding="utf-8") as fh:
        rows = list(csv.DictReader(fh, delimiter="\t"))
    if not rows:
        return None
    r = rows[0]
    return {"contig": r["#rname"], "length": int(r["endpos"]), "meandepth": float(r["meandepth"]),
            "mapq": float(r["meanmapq"])}


def parse_bcftools_stats(path):
    if not path.exists():
        return None
    res = {"records": 0, "snps": 0, "indels": 0, "others": 0, "tstv": None}
    keymap = {"number of records": "records", "number of SNPs": "snps", "number of indels": "indels",
              "number of others": "others"}
    for line in path.read_text(encoding="utf-8").splitlines():
        p = line.split("\t")
        if p[0] == "SN" and p[2].rstrip(":") in keymap:
            res[keymap[p[2].rstrip(":")]] = int(p[3])
        elif p[0] == "TSTV":
            res["tstv"] = float(p[4])
    return res


def parse_benchmark(bench_dir, sample):
    rows = []
    for stage in ("all", "pass"):
        f = bench_dir / f"{sample}.{stage}.benchmark.tsv"
        if f.exists():
            with open(f, encoding="utf-8") as fh:
                for r in csv.DictReader(fh, delimiter="\t"):
                    rows.append({k: (float(v) if k in ("precision", "recall", "f1") else
                                     int(v) if k in ("truth_total", "tp_baseline", "fn", "tp_call", "fp") else v)
                                 for k, v in r.items()})
    return rows


def vcf_keys(path):
    """Tập (chrom, pos, ref, alt) của một VCF đầu ra vcfeval."""
    keys = set()
    if path.exists():
        with gzip.open(path, "rt", encoding="utf-8", errors="replace") as fh:
            for line in fh:
                if line.startswith("#"):
                    continue
                c = line.split("\t", 5)
                for alt in c[4].split(","):
                    keys.add((c[0], int(c[1]), c[3], alt))
    return keys


def classify(ref, alt):
    if alt == "*":
        return "SPANDEL"
    if len(ref) == len(alt):
        return "SNP" if len(ref) == 1 else "MNP"
    return "INDEL"


def parse_variants(vcf_path, tp_keys, fp_keys, fn_keys):
    """Đọc VCF đã chú giải: mỗi bản ghi một dòng, chú giải lấy từ ANN đầu tiên (nặng nhất)."""
    out, impacts, effects = [], {k: 0 for k in IMPACTS}, {}
    if not vcf_path.exists():
        return out, impacts, effects
    with gzip.open(vcf_path, "rt", encoding="utf-8", errors="replace") as fh:
        for line in fh:
            if line.startswith("#"):
                continue
            c = line.rstrip("\n").split("\t")
            chrom, pos, ref, alt, qual = c[0], int(c[1]), c[3], c[4], c[5]
            info = c[7]
            fmt = dict(zip(c[8].split(":"), c[9].split(":"))) if len(c) > 9 else {}
            eff = imp = gene = hgvs_c = hgvs_p = ""
            m = re.search(r"(?:^|;)ANN=([^;]+)", info)
            if m:
                a = m.group(1).split(",")[0].split("|")
                if len(a) > 10:
                    eff, imp, gene, hgvs_c, hgvs_p = a[1], a[2], a[3], a[9], a[10]
            if imp in impacts:
                impacts[imp] += 1
            for e in eff.split("&"):
                if e:
                    effects[e] = effects.get(e, 0) + 1
            key = (chrom, pos, ref, alt)
            giab = "TP" if key in tp_keys else "FP" if key in fp_keys else ""
            try:
                q = round(float(qual), 1)
            except ValueError:
                q = None
            out.append([chrom, pos, ref, alt, classify(ref, alt.split(",")[0]), q,
                        fmt.get("GT", ""), int(fmt["DP"]) if fmt.get("DP", ".").isdigit() else None,
                        gene, eff.replace("&", ", "), imp, hgvs_c, hgvs_p, giab])
    return out, impacts, effects


def parse_trace(path):
    """Tổng thời gian thực (giây) theo tiến trình, từ execution_trace.txt."""
    if not path.exists():
        return []

    def secs(s):
        s = s.strip()
        if s in ("", "-"):
            return 0.0
        total = 0.0
        for val, unit in re.findall(r"([\d.]+)\s*(ms|h|m|s)", s):
            total += float(val) * {"ms": 0.001, "s": 1, "m": 60, "h": 3600}[unit]
        return total

    agg = {}
    with open(path, encoding="utf-8") as fh:
        for r in csv.DictReader(fh, delimiter="\t"):
            if r.get("status") not in ("COMPLETED", "CACHED"):
                continue
            proc = r["name"].split(" (")[0].split(":")[-1]
            a = agg.setdefault(proc, {"process": proc, "tasks": 0, "seconds": 0.0, "peak_rss": r.get("peak_rss", "")})
            a["tasks"] += 1
            a["seconds"] += secs(r.get("realtime", ""))
    return sorted(agg.values(), key=lambda x: -x["seconds"])


def bed_length(path):
    total = 0
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            p = line.split("\t")
            if len(p) >= 3 and not line.startswith(("#", "track", "browser")):
                total += int(p[2]) - int(p[1])
    return total


def first_bed_locus(path):
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            p = line.split("\t")
            if len(p) >= 3 and not line.startswith(("#", "track", "browser")):
                return p[0], int(p[1]) + 1, int(p[2])
    return None


def gtf_to_gene_bed(gtf, dest, region=None):
    """Chuyển GTF thành BED cấp gen (nhẹ cho IGV); chỉ giữ gen giao với region nếu có."""
    n = 0
    with open(gtf, encoding="utf-8", errors="replace") as fh, open(dest, "w", encoding="utf-8", newline="\n") as out:
        for line in fh:
            if line.startswith("#"):
                continue
            p = line.rstrip("\n").split("\t")
            if len(p) < 9 or p[2] != "gene":
                continue
            s, e = int(p[3]) - 1, int(p[4])
            if region and (p[0] != region[0] or e < region[1] - 50000 or s > region[2] + 50000):
                continue
            m = re.search(r'gene_name "([^"]+)"', p[8]) or re.search(r'gene_id "([^"]+)"', p[8])
            # thickStart/thickEnd = toàn gen để IGV vẽ thành khối thay vì đường mảnh
            out.write(f"{p[0]}\t{s}\t{e}\t{m.group(1) if m else '.'}\t0\t{p[6]}\t{s}\t{e}\n")
            n += 1
    return n


# --------------------------------------------------------------------------- main
def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--outdir", required=True, help="Thư mục kết quả của pipeline (vd. results_giab)")
    ap.add_argument("--dataset-info", help="dataset_info.json (mô tả nguồn dữ liệu)")
    ap.add_argument("--intervals", help="BED vùng gọi biến thể (tính độ sâu theo vùng)")
    ap.add_argument("--truth-vcf", help="VCF chuẩn vàng (.vcf.gz + .tbi) để hiển thị trong IGV")
    ap.add_argument("--title", default="Pipeline gọi biến thể dòng mầm — Dashboard kết quả")
    ap.add_argument("--team", default="", help="Dòng tên nhóm hiển thị ở trang bìa và chân trang, vd. \"Nhóm 09: A · B · C\"")
    args = ap.parse_args()
    for opt, path in [("--dataset-info", args.dataset_info), ("--intervals", args.intervals),
                      ("--truth-vcf", args.truth_vcf),
                      ("--truth-vcf (.tbi)", args.truth_vcf and args.truth_vcf + ".tbi")]:
        if path and not Path(path).is_file():
            sys.exit(f"Không tìm thấy file cho {opt}: {path}")

    od = Path(args.outdir).resolve()
    if not (od / "pipeline_info").exists():
        sys.exit(f"Không thấy {od}/pipeline_info — đây có phải thư mục kết quả của pipeline không?")
    dash = od / "dashboard"
    dash.mkdir(exist_ok=True)

    samples = sorted(p.name[: -len(".fastp.json")] for p in (od / "qc" / "fastp").glob("*.fastp.json"))
    if not samples:
        sys.exit("Không tìm thấy mẫu nào (qc/fastp/*.fastp.json).")

    region = first_bed_locus(args.intervals) if args.intervals else None
    region_len = bed_length(args.intervals) if args.intervals else None
    bench_dir = od / "benchmark"

    data = {"title": args.title, "team": args.team, "samples": [], "variants": {}, "generated": datetime.now(timezone.utc).isoformat(timespec="seconds")}
    for s in samples:
        st = parse_samtools_stats(od / "alignment" / "stats" / f"{s}.stats")
        cov = parse_coverage(od / "alignment" / "stats" / f"{s}.coverage.tsv")
        depth = None
        if region_len and st.get("bases mapped (cigar)"):
            depth = round(int(st["bases mapped (cigar)"]) / region_len, 1)
        elif cov:
            depth = round(cov["meandepth"], 1)

        tp = fp = fn = set()
        vdir = bench_dir / f"{s}.pass.vcfeval"
        if vdir.exists():
            tp, fp, fn = vcf_keys(vdir / "tp.vcf.gz"), vcf_keys(vdir / "fp.vcf.gz"), vcf_keys(vdir / "fn.vcf.gz")
        variants, impacts, effects = parse_variants(od / "annotation" / "snpeff" / f"{s}.annotated.vcf.gz", tp, fp, fn)
        data["variants"][s] = variants
        if fn:
            data.setdefault("fn", {})[s] = sorted([k[0], k[1], k[2], k[3], classify(k[2], k[3])] for k in fn)

        data["samples"].append({
            "id": s,
            "fastp": parse_fastp(od / "qc" / "fastp" / f"{s}.fastp.json"),
            "flagstat": parse_flagstat(od / "alignment" / "stats" / f"{s}.flagstat"),
            "dup_pct": parse_markdup(od / "alignment" / "markdup" / f"{s}.markdup.metrics.txt"),
            "depth": depth,
            "depth_basis": "vùng gọi biến thể" if region_len else (f"toàn bộ {cov['contig']}" if cov else ""),
            "mapq": cov["mapq"] if cov else None,
            "error_rate": float(st["error rate"]) if st.get("error rate") else None,
            "insert_size": float(st["insert size average"]) if st.get("insert size average") else None,
            "vcf_all": parse_bcftools_stats(od / "variants" / "filtered" / f"{s}.filtered.bcftools_stats.txt"),
            "vcf_pass": parse_bcftools_stats(od / "variants" / "filtered" / f"{s}.pass.bcftools_stats.txt"),
            "impacts": impacts,
            "effects": dict(sorted(effects.items(), key=lambda kv: -kv[1])[:12]),
            "benchmark": parse_benchmark(bench_dir, s),
        })

    prov = read_json(od / "pipeline_info" / "pipeline_provenance.json") or {}
    data["provenance"] = {k: prov.get(k) for k in ("pipeline", "pipeline_version", "nextflow_version", "run_name", "generated_utc")}
    data["versions"] = prov.get("software_versions", {})
    data["trace"] = parse_trace(od / "pipeline_info" / "execution_trace.txt")
    data["dataset"] = read_json(args.dataset_info)
    if data["dataset"]:
        data["dataset"].pop("sha256", None)
    data["region"] = {"chrom": region[0], "start": region[1], "end": region[2], "length": region_len} if region else None

    # ---- Tài nguyên cho IGV (đường dẫn tương đối so với dashboard/) -------------
    igv = {"tracks": []}
    ref = od / "reference" / "reference.fasta"
    if ref.exists() and (od / "reference" / "reference.fasta.fai").exists():
        igv["fasta"] = "../reference/reference.fasta"
        igv["fai"] = "../reference/reference.fasta.fai"
    gtf = od / "reference" / "reference.gtf"
    if gtf.exists():
        n = gtf_to_gene_bed(gtf, dash / "genes.bed", region)
        if n:
            igv["genes"] = "genes.bed"
    if args.truth_vcf:
        tv = Path(args.truth_vcf)
        shutil.copyfile(tv, dash / "truth.vcf.gz")
        shutil.copyfile(Path(str(tv) + ".tbi"), dash / "truth.vcf.gz.tbi")
        igv["truth"] = "truth.vcf.gz"
    for s in samples:
        bam = od / "alignment" / "markdup" / f"{s}.markdup.bam"
        if not bam.exists():
            bam = od / "alignment" / "sorted" / f"{s}.sorted.bam"
        vcf = od / "annotation" / "snpeff" / f"{s}.annotated.vcf.gz"
        igv["tracks"].append({
            "sample": s,
            "bam": f"../{bam.relative_to(od).as_posix()}" if bam.exists() else None,
            "vcf": f"../{vcf.relative_to(od).as_posix()}" if vcf.exists() and Path(str(vcf) + ".tbi").exists() else None,
        })
    data["igv"] = igv

    # ---- Liên kết tới các báo cáo sẵn có -----------------------------------------
    links = []
    for label, rel in [("MultiQC", "multiqc/multiqc_report.html"),
                       ("Nextflow execution report", "pipeline_info/execution_report.html"),
                       ("Nextflow timeline", "pipeline_info/execution_timeline.html"),
                       ("Sơ đồ DAG", "pipeline_info/pipeline_dag.html")]:
        if (od / rel).exists():
            links.append({"label": label, "href": f"../{rel}"})
    for s in samples:
        for label, rel in [(f"SnpEff · {s}", f"annotation/snpeff/{s}.snpEff.html"),
                           (f"fastp · {s}", f"qc/fastp/{s}.fastp.html")]:
            if (od / rel).exists():
                links.append({"label": label, "href": f"../{rel}"})
    data["links"] = links

    payload = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    template = (HERE / "dashboard_template.html").read_text(encoding="utf-8")
    html = template.replace("/*__DATA__*/null", payload).replace("__TITLE__", html_escape(args.title))
    (dash / "index.html").write_text(html, encoding="utf-8", newline="\n")
    nvar = sum(len(v) for v in data["variants"].values())
    print(f"Đã ghi {dash / 'index.html'} ({len(samples)} mẫu, {nvar} biến thể, {len(html) // 1024} KB)")
    print(f"Mở bằng: python web/serve.py --outdir {args.outdir}")


if __name__ == "__main__":
    main()
