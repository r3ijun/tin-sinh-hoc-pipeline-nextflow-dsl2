param(
    [switch]$KeepTempRuns
)

$ErrorActionPreference = "Stop"
$ImageName = "germline-nf-runner:1.0.0"
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  bioinfo-germline-nf | Reproducibility Check (2 Clean Runs)" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan

docker info --format '{{.ServerVersion}}' | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Docker Desktop is not running. Please start Docker Desktop and retry."
}

docker run --rm `
    -v "${ProjectRoot}:/workspace" `
    -w /workspace `
    $ImageName `
    bash /workspace/tests/run_reproducibility_check.sh test,local

if ($LASTEXITCODE -ne 0) {
    throw "Reproducibility verification failed!"
}

if (-not $KeepTempRuns) {
    Write-Host "Cleaning temporary work_repro_* and results_repro_* directories..." -ForegroundColor Yellow
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue `
        (Join-Path $ProjectRoot "work_repro_1"), `
        (Join-Path $ProjectRoot "work_repro_2"), `
        (Join-Path $ProjectRoot "results_repro_1"), `
        (Join-Path $ProjectRoot "results_repro_2")
}

Write-Host "Reproducibility check completed cleanly!" -ForegroundColor Green
