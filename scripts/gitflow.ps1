param(
    [Parameter(Position = 0)]
    [string]$Command = "help",

    [Parameter(Position = 1)]
    [string]$Action = "",

    [Parameter(Position = 2)]
    [string]$Name = "",

    [string]$RepoRoot = "",
    [string]$TestCommand = ".\test.cmd",
    [switch]$SkipTests
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
    $RepoRoot = Split-Path -Parent $PSScriptRoot
}

function Invoke-Git {
    param([string[]]$GitArgs)
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $output = & git -C $RepoRoot @GitArgs 2>&1
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevEap
    }
    return [PSCustomObject]@{
        ExitCode = $code
        Output   = ($output | Out-String).Trim()
    }
}

function Assert-GitSuccess {
    param(
        [Parameter(Mandatory = $true)]$Result,
        [string]$ContextMessage
    )
    if ($Result.ExitCode -ne 0) {
        Write-Error "$ContextMessage`n$($Result.Output)"
        exit 1
    }
}

function Get-CurrentBranch {
    $res = Invoke-Git @("rev-parse", "--abbrev-ref", "HEAD")
    Assert-GitSuccess $res "No se pudo obtener la rama actual."
    return $res.Output
}

function Test-BranchExists {
    param([string]$BranchName)
    $res = Invoke-Git @("show-ref", "--verify", "--quiet", "refs/heads/$BranchName")
    return ($res.ExitCode -eq 0)
}

function Assert-CleanWorkingTree {
    $res = Invoke-Git @("status", "--porcelain")
    Assert-GitSuccess $res "No se pudo consultar git status."
    if (-not [string]::IsNullOrWhiteSpace($res.Output)) {
        Write-Host "[ERROR] El working tree tiene cambios sin commitear. Haz commit o stash antes de continuar." -ForegroundColor Red
        Write-Host $res.Output
        exit 1
    }
}

function Resolve-TargetName {
    param(
        [string]$Prefix,
        [string]$ExplicitName
    )
    if (-not [string]::IsNullOrWhiteSpace($ExplicitName)) {
        return $ExplicitName.Trim()
    }
    $current = Get-CurrentBranch
    if ($current.StartsWith("$Prefix/")) {
        return $current.Substring($Prefix.Length + 1)
    }
    Write-Host "[ERROR] Debes indicar <nombre> o estar posicionado en una rama '$Prefix/<nombre>' (actual: '$current')." -ForegroundColor Red
    exit 1
}

function Invoke-TestGate {
    if ($SkipTests) {
        Write-Host "[WARN] Compuerta de pruebas omitida por -SkipTests." -ForegroundColor Yellow
        return
    }
    Write-Host "[INFO] Ejecutando compuerta de pruebas ($TestCommand)..." -ForegroundColor Cyan
    Push-Location $RepoRoot
    try {
        if ($TestCommand.EndsWith(".ps1")) {
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $TestCommand
        } else {
            & cmd.exe /c $TestCommand
        }
        $exitCode = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    if ($exitCode -ne 0) {
        Write-Host "[ERROR] Las pruebas fallaron (codigo $exitCode). Merge abortado sin modificar ramas base." -ForegroundColor Red
        exit 1
    }
    Write-Host "[OK] Pruebas en verde." -ForegroundColor Green
}

function Show-Help {
    Write-Host "Uso: .\gitflow.cmd <comando> [accion] [nombre]"
    Write-Host ""
    Write-Host "Comandos:"
    Write-Host "  status                      Muestra la rama actual, estado y ramas Gitflow activas."
    Write-Host "  feature start <NN-feature>  Crea feature/<NN-feature> desde development."
    Write-Host "  feature finish [nombre]     Ejecuta .\test.cmd, merge --no-ff a development y borra rama."
    Write-Host "  release start <version>     Crea release/<version> desde development."
    Write-Host "  release finish [version]    Ejecuta .\test.cmd, merge a main + tag + back-merge a development."
    Write-Host "  hotfix start <slug>         Crea hotfix/<slug> desde main."
    Write-Host "  hotfix finish [slug]        Ejecuta .\test.cmd, merge a main + back-merge a development."
}

function Show-Status {
    $current = Get-CurrentBranch
    $statusRes = Invoke-Git @("status", "--porcelain")
    $treeState = if ([string]::IsNullOrWhiteSpace($statusRes.Output)) { "clean" } else { "dirty" }

    $role = "other"
    if ($current -eq "main" -or $current -eq "development") {
        $role = $current
    } elseif ($current -match "^(feature|release|hotfix)/") {
        $role = $Matches[1]
    }

    Write-Host "=================================================="
    Write-Host " Gitflow Status"
    Write-Host "=================================================="
    Write-Host "Rama actual  : $current ($role)"
    Write-Host "Working tree : $treeState"

    foreach ($prefix in @("feature", "release", "hotfix")) {
        $branches = Invoke-Git @("branch", "--list", "$prefix/*")
        if (-not [string]::IsNullOrWhiteSpace($branches.Output)) {
            Write-Host "Ramas $prefix activos:"
            Write-Host $branches.Output
        }
    }
}

function Start-FlowBranch {
    param(
        [string]$Prefix,
        [string]$BaseBranch,
        [string]$TargetName
    )
    if ([string]::IsNullOrWhiteSpace($TargetName)) {
        Write-Host "[ERROR] Debes indicar un nombre para la rama $Prefix." -ForegroundColor Red
        exit 1
    }
    Assert-CleanWorkingTree
    if (-not (Test-BranchExists $BaseBranch)) {
        Write-Host "[ERROR] La rama base '$BaseBranch' no existe." -ForegroundColor Red
        exit 1
    }
    $fullBranch = "$Prefix/$TargetName"
    if (Test-BranchExists $fullBranch) {
        Write-Host "[ERROR] La rama '$fullBranch' ya existe." -ForegroundColor Red
        exit 1
    }
    Assert-GitSuccess (Invoke-Git @("checkout", $BaseBranch)) "No se pudo cambiar a '$BaseBranch'."
    Assert-GitSuccess (Invoke-Git @("checkout", "-b", $fullBranch)) "No se pudo crear '$fullBranch'."
    Write-Host "[OK] Rama '$fullBranch' creada desde '$BaseBranch'." -ForegroundColor Green
}

function Finish-FeatureBranch {
    param([string]$TargetName)
    $resolved = Resolve-TargetName -Prefix "feature" -ExplicitName $TargetName
    $fullBranch = "feature/$resolved"
    Assert-CleanWorkingTree
    if (-not (Test-BranchExists $fullBranch)) {
        Write-Host "[ERROR] La rama '$fullBranch' no existe." -ForegroundColor Red
        exit 1
    }
    if (-not (Test-BranchExists "development")) {
        Write-Host "[ERROR] La rama base 'development' no existe." -ForegroundColor Red
        exit 1
    }

    Invoke-TestGate

    Assert-GitSuccess (Invoke-Git @("checkout", "development")) "No se pudo cambiar a 'development'."
    Assert-GitSuccess (Invoke-Git @("merge", "--no-ff", $fullBranch, "-m", "Merge branch '$fullBranch' into development")) "Error al hacer merge de '$fullBranch' en 'development'. Resuelve conflictos manualmente."
    Assert-GitSuccess (Invoke-Git @("branch", "-d", $fullBranch)) "No se pudo eliminar la rama local '$fullBranch'."
    Write-Host "[OK] '$fullBranch' integrada en 'development' y eliminada." -ForegroundColor Green
}

function Finish-DualTargetBranch {
    param(
        [string]$Prefix,
        [string]$TargetName,
        [bool]$CreateTag
    )
    $resolved = Resolve-TargetName -Prefix $Prefix -ExplicitName $TargetName
    $fullBranch = "$Prefix/$resolved"
    Assert-CleanWorkingTree
    if (-not (Test-BranchExists $fullBranch)) {
        Write-Host "[ERROR] La rama '$fullBranch' no existe." -ForegroundColor Red
        exit 1
    }
    if (-not (Test-BranchExists "main") -or -not (Test-BranchExists "development")) {
        Write-Host "[ERROR] Deben existir las ramas 'main' y 'development'." -ForegroundColor Red
        exit 1
    }

    Invoke-TestGate

    Assert-GitSuccess (Invoke-Git @("checkout", "main")) "No se pudo cambiar a 'main'."
    Assert-GitSuccess (Invoke-Git @("merge", "--no-ff", $fullBranch, "-m", "Merge branch '$fullBranch' into main")) "Error al hacer merge de '$fullBranch' en 'main'."

    if ($CreateTag) {
        $tagName = if ($resolved.StartsWith("v")) { $resolved } else { "v$resolved" }
        Assert-GitSuccess (Invoke-Git @("tag", "-a", $tagName, "-m", "Release $tagName")) "No se pudo crear el tag '$tagName'."
        Write-Host "[OK] Tag '$tagName' creado en 'main'." -ForegroundColor Green
    }

    Assert-GitSuccess (Invoke-Git @("checkout", "development")) "No se pudo cambiar a 'development'."
    Assert-GitSuccess (Invoke-Git @("merge", "--no-ff", $fullBranch, "-m", "Merge branch '$fullBranch' into development")) "Error al hacer back-merge de '$fullBranch' en 'development'."
    Assert-GitSuccess (Invoke-Git @("branch", "-d", $fullBranch)) "No se pudo eliminar la rama local '$fullBranch'."
    Write-Host "[OK] '$fullBranch' integrada en 'main' y 'development', y eliminada." -ForegroundColor Green
}

switch ($Command.ToLowerInvariant()) {
    "status" {
        Show-Status
    }
    "feature" {
        switch ($Action.ToLowerInvariant()) {
            "start"  { Start-FlowBranch -Prefix "feature" -BaseBranch "development" -TargetName $Name }
            "finish" { Finish-FeatureBranch -TargetName $Name }
            default  { Show-Help; exit 1 }
        }
    }
    "release" {
        switch ($Action.ToLowerInvariant()) {
            "start"  { Start-FlowBranch -Prefix "release" -BaseBranch "development" -TargetName $Name }
            "finish" { Finish-DualTargetBranch -Prefix "release" -TargetName $Name -CreateTag $true }
            default  { Show-Help; exit 1 }
        }
    }
    "hotfix" {
        switch ($Action.ToLowerInvariant()) {
            "start"  { Start-FlowBranch -Prefix "hotfix" -BaseBranch "main" -TargetName $Name }
            "finish" { Finish-DualTargetBranch -Prefix "hotfix" -TargetName $Name -CreateTag $false }
            default  { Show-Help; exit 1 }
        }
    }
    "help" {
        Show-Help
    }
    default {
        Show-Help
        exit 1
    }
}
