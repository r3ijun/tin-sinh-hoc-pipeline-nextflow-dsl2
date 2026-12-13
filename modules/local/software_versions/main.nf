process SOFTWARE_VERSIONS {
    tag "provenance"
    label 'process_single'

    conda "conda-forge::python=3.11 conda-forge::pyyaml=6.0.2"

    publishDir "${params.outdir}/pipeline_info", mode: params.publish_dir_mode, pattern: "*.{yml,json}"

    input:
    path version_files, stageAs: 'versions_*.yml'
    path checksum_files, stageAs: 'checksum_*.sha256'
    val nextflow_version
    val pipeline_version
    val run_name

    output:
    path "software_versions.yml",     emit: yml
    path "software_versions_mqc.yml", emit: mqc_yml
    path "pipeline_provenance.json",  emit: provenance

    script:
    """
    python3 - << 'PYEOF'
import datetime
import glob
import json
import yaml

merged = {}
for vf in sorted(glob.glob("versions_*.yml")):
    with open(vf, "r", encoding="utf-8") as fh:
        data = yaml.safe_load(fh) or {}
    for proc, tools in data.items():
        proc_clean = proc.split(":")[-1]
        if proc_clean not in merged:
            merged[proc_clean] = {}
        if isinstance(tools, dict):
            for tool, ver in tools.items():
                merged[proc_clean][tool] = str(ver).strip()

merged["Workflow"] = {
    "bioinfo-germline-nf": "${pipeline_version}",
    "Nextflow": "${nextflow_version}",
}

# Write clean software_versions.yml
with open("software_versions.yml", "w", encoding="utf-8") as out:
    yaml.safe_dump(merged, out, sort_keys=True, allow_unicode=True)

# Flatten unique tool versions for MultiQC HTML table
unique_tools = {}
for proc, tools in sorted(merged.items()):
    for tool, ver in sorted(tools.items()):
        unique_tools.setdefault(tool, ver)

rows = []
for tool, ver in sorted(unique_tools.items()):
    rows.append(f"<tr><td><strong>{tool}</strong></td><td><code>{ver}</code></td></tr>")

html_table = (
    '<table class="table table-sm table-striped">'
    '<thead><tr><th>Công cụ / Thành phần</th><th>Phiên bản</th></tr></thead>'
    '<tbody>' + "".join(rows) + '</tbody></table>'
)

mqc_payload = {
    "id": "software_versions",
    "section_name": "Phiên bản phần mềm (Software Versions)",
    "description": "Các phiên bản công cụ được thu thập tự động từ từng tiến trình Nextflow nhằm đảm bảo khả năng truy xuất nguồn gốc và tái lập.",
    "plot_type": "html",
    "data": html_table,
}
with open("software_versions_mqc.yml", "w", encoding="utf-8") as out:
    yaml.safe_dump(mqc_payload, out, sort_keys=False, allow_unicode=True)

# Collect input file SHA-256 checksums for full provenance
checksums = {}
for cf in sorted(glob.glob("checksum_*.sha256")):
    with open(cf, "r", encoding="utf-8") as fh:
        for line in fh:
            parts = line.strip().split()
            if len(parts) >= 2:
                checksums[parts[1]] = parts[0]

provenance = {
    "pipeline": "bioinfo-germline-nf",
    "pipeline_version": "${pipeline_version}",
    "nextflow_version": "${nextflow_version}",
    "run_name": "${run_name}",
    "generated_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "software_versions": unique_tools,
    "process_versions": merged,
    "input_sha256": checksums,
}
with open("pipeline_provenance.json", "w", encoding="utf-8") as out:
    json.dump(provenance, out, indent=2, ensure_ascii=False)
PYEOF
    """
}
