param(
    [string]$OutDir = "results",
    [switch]$Resume,
    [switch]$RebuildImage,
    [switch]$SkipVerify
)

$ErrorActionPreference = "Stop"
$ImageName = "germline-nf-runner:1.0.0"
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  bioinfo-germline-nf | Reproducible Docker Runner (Windows)" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "Project root : $ProjectRoot"
Write-Host "Output dir   : $OutDir"

# Check Docker daemon
docker info --format '{{.ServerVersion}}' | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Docker Desktop is not running. Please start Docker Desktop and retry."
}

# Build runner image if missing or requested
$imageExists = docker images -q $ImageName
if (-not $imageExists -or $RebuildImage) {
    Write-Host "[1/3] Building reproducible Docker image ($ImageName)..." -ForegroundColor Yellow
    docker build -t $ImageName -f (Join-Path $ProjectRoot "docker/Dockerfile") (Join-Path $ProjectRoot "docker")
    if ($LASTEXITCODE -ne 0) { throw "Docker build failed." }
} else {
    Write-Host "[1/3] Using existing Docker image ($ImageName)." -ForegroundColor Green
}

# Build Nextflow command
$resumeFlag = if ($Resume) { "-resume" } else { "" }
$nfCmd = "nextflow run /workspace/main.nf -profile test,local --outdir /workspace/$OutDir -work-dir /workspace/work $resumeFlag"

Write-Host "[2/3] Executing Nextflow pipeline inside container..." -ForegroundColor Yellow
docker run --rm `
    -v "${ProjectRoot}:/workspace" `
    -w /workspace `
    $ImageName `
    bash -c $nfCmd

if ($LASTEXITCODE -ne 0) {
    throw "Nextflow pipeline execution failed (exit code $LASTEXITCODE)."
}

if (-not $SkipVerify) {
    Write-Host "[3/3] Running automated output verification..." -ForegroundColor Yellow
    docker run --rm `
        -v "${ProjectRoot}:/workspace" `
        -w /workspace `
        $ImageName `
        python3 /workspace/tests/verify_outputs.py --outdir "/workspace/$OutDir" --samplesheet /workspace/assets/samplesheet_test.csv

    if ($LASTEXITCODE -ne 0) {
        throw "Automated output verification failed."
    }
}

Write-Host "============================================================" -ForegroundColor Green
Write-Host "  DONE! MultiQC report: $OutDir\multiqc\multiqc_report.html" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Green
