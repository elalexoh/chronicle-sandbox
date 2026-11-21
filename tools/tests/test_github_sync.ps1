$ErrorActionPreference = "Stop"

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Resolve-Path (Join-Path $scriptRoot "..\..")
$syncScript = Join-Path $repoRoot "tools\github_sync.ps1"
$roadmapFile = Join-Path $repoRoot "docs\roadmap\hito_01_mazmorra_tutorial.md"

. $syncScript

$script:Passed = 0
$script:Failed = 0

function Assert-Equal {
    param($Expected, $Actual, [string]$Message)
    if ($Expected -ne $Actual) {
        $script:Failed++
        Write-Host "[FAIL] $Message | Expected: '$Expected', Actual: '$Actual'" -ForegroundColor Red
    } else {
        $script:Passed++
        Write-Host "[PASS] $Message" -ForegroundColor Green
    }
}

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) {
        $script:Failed++
        Write-Host "[FAIL] $Message" -ForegroundColor Red
    } else {
        $script:Passed++
        Write-Host "[PASS] $Message" -ForegroundColor Green
    }
}

# Test 1: Parseo de Hito 1 Mazmorra Tutorial
$roadmap = ConvertFrom-RoadmapMarkdown -Path $roadmapFile
Assert-Equal "Hito 1: Mazmorra Tutorial" $roadmap.Milestone "T1.1 Milestone parseado correctamente"
Assert-Equal 3 $roadmap.Features.Count "T1.2 Se parsearon 3 Features"
$totalTasks = ($roadmap.Features | ForEach-Object { $_.Tasks.Count } | Measure-Object -Sum).Sum
Assert-Equal 7 $totalTasks "T1.3 Se parsearon 7 Tareas Atomicas"
Assert-Equal "H1-F01-T01" $roadmap.Features[0].Tasks[0].Id "T1.4 Primer ID atomico correcto"
Assert-Equal "area:scenes" $roadmap.Features[0].Tasks[0].AreaLabel "T1.5 Area label parseada"

# Test 2: Sincronizacion inicial con FakeGhExecutor
$recordedCalls = New-Object System.Collections.Generic.List[string]
$nextIssueNum = 100

$fakeEmptyGh = {
    param([string[]]$GhArgs)
    $cmdLine = $GhArgs -join " "
    $recordedCalls.Add($cmdLine)
    $global:LASTEXITCODE = 0

    if ($GhArgs[0] -eq "auth" -and $GhArgs[1] -eq "status") { return "Logged in" }
    if ($GhArgs[0] -eq "label" -and $GhArgs[1] -eq "list") { return "[]" }
    if ($GhArgs[0] -eq "api" -and $cmdLine -like "*milestones?state=all*") { return "[]" }
    if ($GhArgs[0] -eq "issue" -and $GhArgs[1] -eq "list") { return "[]" }
    if ($GhArgs[0] -eq "issue" -and $GhArgs[1] -eq "create") {
        $script:nextIssueNum++
        return "https://github.com/elalexoh/chronicle-sandbox/issues/$($script:nextIssueNum)"
    }
    return "{}"
}

$res1 = Sync-RoadmapToGitHub -Roadmap $roadmap -GhExecutor $fakeEmptyGh
Assert-Equal 3 $res1.FeaturesCreated "T2.1 Crea 3 Features en repo vacio"
Assert-Equal 7 $res1.TasksCreated "T2.2 Crea 7 Tasks atomicas en repo vacio"
Assert-True ($recordedCalls -contains "api repos/{owner}/{repo}/milestones -X POST -f title=Hito 1: Mazmorra Tutorial -f description=$($roadmap.Objective)") "T2.3 Crea el Milestone en GitHub"

# Test 3: Idempotencia y cierre automatico
$recordedCalls2 = New-Object System.Collections.Generic.List[string]
$roadmapModified = ConvertFrom-RoadmapMarkdown -Path $roadmapFile
foreach ($f in $roadmapModified.Features) {
    foreach ($t in $f.Tasks) { $t.Done = $false }
}
$roadmapModified.Features[0].Tasks[0].Done = $true

$fakeExistingGh = {
    param([string[]]$GhArgs)
    $cmdLine = $GhArgs -join " "
    $recordedCalls2.Add($cmdLine)
    $global:LASTEXITCODE = 0

    if ($GhArgs[0] -eq "auth" -and $GhArgs[1] -eq "status") { return "Logged in" }
    if ($GhArgs[0] -eq "label" -and $GhArgs[1] -eq "list") {
        return '[{"name":"sdd:feature"},{"name":"sdd:task"},{"name":"area:core"},{"name":"area:adapters"},{"name":"area:scenes"},{"name":"area:tooling"}]'
    }
    if ($GhArgs[0] -eq "api" -and $cmdLine -like "*milestones?state=all*") {
        return '[{"title":"Hito 1: Mazmorra Tutorial","number":1}]'
    }
    if ($GhArgs[0] -eq "issue" -and $GhArgs[1] -eq "list") {
        return '[{"number":10,"title":"[H1-F01] Cierre de Flujo","state":"OPEN"},{"number":11,"title":"[H1-F01-T01] Auditar","state":"OPEN"}]'
    }
    if ($GhArgs[0] -eq "issue" -and $GhArgs[1] -eq "create") {
        return "https://github.com/elalexoh/chronicle-sandbox/issues/200"
    }
    return ""
}

$res2 = Sync-RoadmapToGitHub -Roadmap $roadmapModified -GhExecutor $fakeExistingGh
Assert-Equal 1 $res2.FeaturesSkipped "T3.1 Omite Feature ya existente [H1-F01]"
Assert-Equal 2 $res2.FeaturesCreated "T3.2 Crea solo las 2 Features faltantes"
Assert-Equal 1 $res2.TasksSkipped "T3.3 Omite Task ya existente [H1-F01-T01]"
Assert-Equal 1 $res2.TasksClosed "T3.4 Cierra Task marcada [x] en roadmap"
Assert-True (($recordedCalls2 | Where-Object { $_ -like "issue close 11*" }).Count -eq 1) "T3.5 Invoca gh issue close 11"

# Test 4: DryRun no muta
$recordedCalls3 = New-Object System.Collections.Generic.List[string]
$fakeDryGh = {
    param([string[]]$GhArgs)
    $recordedCalls3.Add(($GhArgs -join " "))
    $global:LASTEXITCODE = 0
    if ($GhArgs[0] -eq "auth") { return "Logged in" }
    if ($GhArgs[0] -eq "label" -and $GhArgs[1] -eq "list") { return "[]" }
    if ($GhArgs[0] -eq "api") { return "[]" }
    if ($GhArgs[0] -eq "issue" -and $GhArgs[1] -eq "list") { return "[]" }
    return ""
}

$null = Sync-RoadmapToGitHub -Roadmap $roadmap -GhExecutor $fakeDryGh -DryRunMode
$mutations = $recordedCalls3 | Where-Object { $_ -like "issue create*" -or $_ -like "label create*" -or $_ -like "*-X POST*" }
Assert-Equal 0 $mutations.Count "T4.1 DryRun no ejecuta mutaciones en GitHub"

# Test 5: Error cuando gh no esta autenticado
$fakeUnauthGh = {
    param([string[]]$GhArgs)
    $global:LASTEXITCODE = 1
    return "not logged in"
}
$threw = $false
try {
    $null = Sync-RoadmapToGitHub -Roadmap $roadmap -GhExecutor $fakeUnauthGh
} catch {
    $threw = $true
}
Assert-True $threw "T5.1 Lanza error claro cuando gh auth status falla"

# Test 6: Descubrimiento multi-hito y unicidad de IDs H0A..H6
$roadmapDir = Join-Path $repoRoot "docs\roadmap"
$allFiles = Resolve-RoadmapFiles -RoadmapDir $roadmapDir
Assert-Equal 9 $allFiles.Count "T6.1 Resolve-RoadmapFiles descubre 9 hitos (hito_00a..hito_06)"

$seenIds = @{}
$duplicateCount = 0
foreach ($f in $allFiles) {
    $parsedHito = ConvertFrom-RoadmapMarkdown -Path $f
    foreach ($feat in $parsedHito.Features) {
        if ($seenIds.ContainsKey($feat.Id)) { $duplicateCount++ }
        $seenIds[$feat.Id] = $true
        foreach ($tsk in $feat.Tasks) {
            if ($seenIds.ContainsKey($tsk.Id)) { $duplicateCount++ }
            $seenIds[$tsk.Id] = $true
        }
    }
}
Assert-Equal 0 $duplicateCount "T6.2 Cero colisiones de IDs entre H0A..H5"
Assert-True ($seenIds.Count -ge 50) "T6.3 Total de IDs unicos H0A..H5 >= 50 ($($seenIds.Count))"

# Test 7: Cierre automatico al crear tarea ya marcada [x] (ej. H0A)
$recordedCalls4 = New-Object System.Collections.Generic.List[string]
$fakeCreateClosedGh = {
    param([string[]]$GhArgs)
    $cmdLine = $GhArgs -join " "
    $recordedCalls4.Add($cmdLine)
    $global:LASTEXITCODE = 0
    if ($GhArgs[0] -eq "auth") { return "Logged in" }
    if ($GhArgs[0] -eq "label" -and $GhArgs[1] -eq "list") { return "[]" }
    if ($GhArgs[0] -eq "api" -and $cmdLine -like "*milestones?state=all*") { return "[]" }
    if ($GhArgs[0] -eq "issue" -and $GhArgs[1] -eq "list") { return "[]" }
    if ($GhArgs[0] -eq "issue" -and $GhArgs[1] -eq "create") { return "https://github.com/elalexoh/chronicle-sandbox/issues/301" }
    return ""
}
$h0a = ConvertFrom-RoadmapMarkdown -Path (Join-Path $roadmapDir "hito_00a_infraestructura_tooling.md")
$res4 = Sync-RoadmapToGitHub -Roadmap $h0a -GhExecutor $fakeCreateClosedGh
Assert-Equal 4 $res4.TasksClosed "T7.1 Cierra las 4 tareas [x] de H0A al crearlas"
Assert-True (($recordedCalls4 | Where-Object { $_ -like "issue close 301*" }).Count -eq 4) "T7.2 Invoca gh issue close para tareas creadas como [x]"

Write-Host "`nResultado: $script:Passed pasaron, $script:Failed fallaron."
if ($script:Failed -gt 0) { exit 1 }
exit 0
