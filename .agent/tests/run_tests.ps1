#
# Chronicle System Test Suite Runner
# Runs all test_*.lua files using standalone LuaJIT
# Compatible with Windows PowerShell 5.1+
#

$ErrorActionPreference = "Stop"

# Locate luajit.exe
$cmd = Get-Command luajit -ErrorAction SilentlyContinue
if ($cmd) {
    $luajit = $cmd.Source
} else {
    $fallback = "C:\Users\Phili\AppData\Local\Programs\LuaJIT\bin\luajit.exe"
    if (Test-Path $fallback) {
        $luajit = $fallback
    } else {
        Write-Error "Could not find luajit.exe on PATH or at $fallback"
        exit 1
    }
}

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$parentDir = Split-Path -Parent $scriptDir
if ((Split-Path -Leaf $parentDir) -eq ".agent") {
    $rulesetRoot = Split-Path -Parent $parentDir
} else {
    $rulesetRoot = $parentDir
}
$testFiles = Get-ChildItem -Path $scriptDir -Filter "test_*.lua" | Sort-Object Name

$validator = Join-Path $rulesetRoot "..\..\..\..\fgu-dev-agent\plugins\fgu-dev\scripts\fgu_validate.py"
$pythonCmd = Get-Command python -ErrorAction SilentlyContinue
if ((Test-Path $validator) -and $pythonCmd) {
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host " Phase 1: Running Static Pre-/reload Validator" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
    & $pythonCmd.Source $validator $rulesetRoot
    if ($LASTEXITCODE -ne 0) {
        Write-Host "STATIC VALIDATION FAILED (Exit Code $LASTEXITCODE)" -ForegroundColor Red
        exit 1
    }
} elseif (-not (Test-Path $validator)) {
    Write-Host "WARNING: Shared validator not found at $validator; skipping static checks." -ForegroundColor Yellow
}

if (-not $testFiles -or $testFiles.Count -eq 0) {
    Write-Host "No test files found matching test_*.lua in $scriptDir" -ForegroundColor Yellow
    exit 0
}

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host " Running Chronicle System Ruleset Unit Tests via LuaJIT" -ForegroundColor Cyan
Write-Host " Runner: $luajit" -ForegroundColor DarkGray
Write-Host "============================================================" -ForegroundColor Cyan

$allPassed = $true
$totalFiles = $testFiles.Count
$passedFiles = 0

foreach ($file in $testFiles) {
    Write-Host "`n>>> Running: $($file.Name)" -ForegroundColor White
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    
    $p = Start-Process -FilePath $luajit -ArgumentList "`"$($file.FullName)`"" -WorkingDirectory $rulesetRoot -NoNewWindow -PassThru -Wait
    $sw.Stop()
    $elapsedMs = [math]::Round($sw.Elapsed.TotalMilliseconds, 1)
    
    if ($p.ExitCode -eq 0) {
        Write-Host "PASS: $($file.Name) ($elapsedMs ms)" -ForegroundColor Green
        $passedFiles++
    } else {
        Write-Host "FAIL: $($file.Name) (Exit Code $($p.ExitCode))" -ForegroundColor Red
        $allPassed = $false
    }
}

Write-Host "`n============================================================" -ForegroundColor Cyan
if ($allPassed) {
    Write-Host " ALL TEST SUITES PASSED ($passedFiles / $totalFiles)" -ForegroundColor Green
    Write-Host "============================================================" -ForegroundColor Cyan
    exit 0
} else {
    $failed = $totalFiles - $passedFiles
    Write-Host " SOME TEST SUITES FAILED ($failed / $totalFiles failed)" -ForegroundColor Red
    Write-Host "============================================================" -ForegroundColor Cyan
    exit 1
}
