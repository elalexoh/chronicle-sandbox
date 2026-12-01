$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$gitflowScript = Join-Path $PSScriptRoot "gitflow.ps1"
$tempRepo = Join-Path $env:TEMP ("clone_ffcc_gitflow_test_" + [Guid]::NewGuid().ToString("N"))

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) {
        throw "ASSERTION FAILED: $Message"
    }
}

function Invoke-GitflowTest {
    param([string[]]$CliArgs)
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $gitflowScript @CliArgs -RepoRoot $tempRepo | Out-Null
    return $LASTEXITCODE
}

try {
    New-Item -ItemType Directory -Path $tempRepo -Force | Out-Null
    & git -C $tempRepo init -b main | Out-Null
    & git -C $tempRepo config user.name "Test Runner" | Out-Null
    & git -C $tempRepo config user.email "test@example.com" | Out-Null

    Set-Content -Path (Join-Path $tempRepo "README.md") -Value "init"
    Set-Content -Path (Join-Path $tempRepo "fake_pass.cmd") -Value "@echo off`r`nexit /b 0"
    Set-Content -Path (Join-Path $tempRepo "fake_fail.cmd") -Value "@echo off`r`nexit /b 1"
    & git -C $tempRepo add -A | Out-Null
    & git -C $tempRepo commit -m "chore: init" | Out-Null
    & git -C $tempRepo checkout -b development | Out-Null

    # 1. status
    $code = Invoke-GitflowTest @("status")
    Assert-True ($code -eq 0) "gitflow status debe retornar 0"

    # 2. feature start
    $code = Invoke-GitflowTest @("feature", "start", "01-demo")
    Assert-True ($code -eq 0) "feature start debe retornar 0"
    $branch = (& git -C $tempRepo rev-parse --abbrev-ref HEAD).Trim()
    Assert-True ($branch -eq "feature/01-demo") "Debe estar en feature/01-demo (actual: $branch)"

    # 3. feature finish con working tree sucio debe fallar
    Set-Content -Path (Join-Path $tempRepo "feature.txt") -Value "feat"
    $code = Invoke-GitflowTest @("feature", "finish", "-TestCommand", ".\fake_pass.cmd")
    Assert-True ($code -ne 0) "feature finish con working tree sucio debe fallar"

    # 4. commit + feature finish con fake_fail.cmd debe abortar sin mergear a development
    & git -C $tempRepo add feature.txt | Out-Null
    & git -C $tempRepo commit -m "feat: demo" | Out-Null
    $code = Invoke-GitflowTest @("feature", "finish", "-TestCommand", ".\fake_fail.cmd")
    Assert-True ($code -ne 0) "feature finish con tests fallidos debe fallar"
    $branchAfterFail = (& git -C $tempRepo rev-parse --abbrev-ref HEAD).Trim()
    Assert-True ($branchAfterFail -eq "feature/01-demo") "Tras fallo debe permanecer en feature/01-demo"

    # 5. feature finish con fake_pass.cmd debe mergear --no-ff a development y borrar rama
    $code = Invoke-GitflowTest @("feature", "finish", "-TestCommand", ".\fake_pass.cmd")
    Assert-True ($code -eq 0) "feature finish con tests en verde debe retornar 0"
    $branchAfterPass = (& git -C $tempRepo rev-parse --abbrev-ref HEAD).Trim()
    Assert-True ($branchAfterPass -eq "development") "Debe volver a development"
    Assert-True (Test-Path (Join-Path $tempRepo "feature.txt")) "feature.txt debe existir en development"
    $parents = (& git -C $tempRepo rev-list --parents -n 1 HEAD).Trim().Split(" ")
    Assert-True ($parents.Count -eq 3) "El merge a development debe ser --no-ff (2 padres)"
    & git -C $tempRepo show-ref --verify --quiet "refs/heads/feature/01-demo"
    Assert-True ($LASTEXITCODE -ne 0) "La rama feature/01-demo debe haberse eliminado"

    # 6. release start + finish
    $code = Invoke-GitflowTest @("release", "start", "1.0.0")
    Assert-True ($code -eq 0) "release start debe retornar 0"
    Set-Content -Path (Join-Path $tempRepo "VERSION.txt") -Value "1.0.0"
    & git -C $tempRepo add VERSION.txt | Out-Null
    & git -C $tempRepo commit -m "chore: bump 1.0.0" | Out-Null
    $code = Invoke-GitflowTest @("release", "finish", "-TestCommand", ".\fake_pass.cmd")
    Assert-True ($code -eq 0) "release finish debe retornar 0"
    & git -C $tempRepo show-ref --verify --quiet "refs/tags/v1.0.0"
    Assert-True ($LASTEXITCODE -eq 0) "Debe existir tag v1.0.0"
    & git -C $tempRepo checkout main | Out-Null
    Assert-True (Test-Path (Join-Path $tempRepo "VERSION.txt")) "VERSION.txt debe existir en main"

    # 7. hotfix start + finish
    $code = Invoke-GitflowTest @("hotfix", "start", "fix-crash")
    Assert-True ($code -eq 0) "hotfix start debe retornar 0"
    Set-Content -Path (Join-Path $tempRepo "hotfix.txt") -Value "fixed"
    & git -C $tempRepo add hotfix.txt | Out-Null
    & git -C $tempRepo commit -m "fix: crash" | Out-Null
    $code = Invoke-GitflowTest @("hotfix", "finish", "-TestCommand", ".\fake_pass.cmd")
    Assert-True ($code -eq 0) "hotfix finish debe retornar 0"
    Assert-True (Test-Path (Join-Path $tempRepo "hotfix.txt")) "hotfix.txt debe existir en development tras back-merge"
    & git -C $tempRepo checkout main | Out-Null
    Assert-True (Test-Path (Join-Path $tempRepo "hotfix.txt")) "hotfix.txt debe existir en main"

    Write-Host "[PASS] Todos los escenarios de Gitflow pasaron (7/7)." -ForegroundColor Green
    exit 0
}
finally {
    if (Test-Path $tempRepo) {
        Remove-Item -Path $tempRepo -Recurse -Force -ErrorAction SilentlyContinue
    }
}
