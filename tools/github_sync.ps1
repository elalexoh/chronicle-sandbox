param(
    [string]$RoadmapPath = "",
    [switch]$Status,
    [switch]$DryRun,
    [switch]$Sync
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function ConvertFrom-RoadmapMarkdown {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "No se encontro el archivo de roadmap: $Path"
    }

    $lines = Get-Content -LiteralPath $Path -Encoding UTF8
    $roadmap = [ordered]@{
        Milestone = ""
        Objective = ""
        Features  = @()
    }

    $currentFeature = $null

    foreach ($rawLine in $lines) {
        $line = $rawLine.Trim()

        if ($line -match '^- \*\*Milestone\*\*:\s*`([^`]+)`') {
            $roadmap.Milestone = $Matches[1].Trim()
            continue
        }
        if ($line -match '^- \*\*Objetivo\*\*:\s*(.+)$') {
            $roadmap.Objective = $Matches[1].Trim()
            continue
        }
        if ($line -match '^##\s+\[(H\d+[A-Z]?-F\d+)\]\s+(.+)$') {
            if ($null -ne $currentFeature) {
                $roadmap.Features += $currentFeature
            }
            $currentFeature = [ordered]@{
                Id          = $Matches[1].Trim()
                Title       = $Matches[2].Trim()
                Labels      = @("sdd:feature")
                Description = ""
                Tasks       = @()
            }
            continue
        }

        if ($null -eq $currentFeature) { continue }

        if ($line -match '^- \*\*Labels\*\*:\s*(.+)$') {
            $parsedLabels = @()
            foreach ($part in ($Matches[1] -split ',')) {
                $clean = $part.Trim().Trim('`')
                if (-not [string]::IsNullOrWhiteSpace($clean)) {
                    $parsedLabels += $clean
                }
            }
            if ($parsedLabels.Count -gt 0) {
                $currentFeature.Labels = $parsedLabels
            }
            continue
        }

        if ($line -match '^- \*\*Descripción\*\*:\s*(.+)$') {
            $currentFeature.Description = $Matches[1].Trim()
            continue
        }

        if ($line -match '^- \[([ xX])\]\s+`\[(H\d+[A-Z]?-F\d+-T\d+)\]`\s+(.+)$') {
            $isDone = ($Matches[1] -ne ' ')
            $taskId = $Matches[2].Trim()
            $rest = $Matches[3].Trim()
            $segments = $rest -split '\s*\|\s*'

            $taskTitle = $segments[0].Trim()
            $areaLabel = "area:scenes"
            $targetFile = ""
            $verifyCmd = ""

            for ($i = 1; $i -lt $segments.Count; $i++) {
                $seg = $segments[$i].Trim()
                if ($seg -match '^`?(area:[^`\s]+)`?$') {
                    $areaLabel = $Matches[1]
                } elseif ($seg -match '^Archivo:\s*`?([^`]+)`?$') {
                    $targetFile = $Matches[1].Trim()
                } elseif ($seg -match '^Verificar:\s*(.+)$') {
                    $verifyCmd = $Matches[1].Trim()
                }
            }

            $currentFeature.Tasks += [ordered]@{
                Id         = $taskId
                Title      = $taskTitle
                Done       = $isDone
                AreaLabel  = $areaLabel
                TargetFile = $targetFile
                VerifyCmd  = $verifyCmd
            }
        }
    }

    if ($null -ne $currentFeature) {
        $roadmap.Features += $currentFeature
    }

    if ([string]::IsNullOrWhiteSpace($roadmap.Milestone)) {
        throw "El archivo $Path no define '- **Milestone**: `...`'."
    }

    return $roadmap
}

function Resolve-GhExecutable {
    $cmd = Get-Command gh -ErrorAction SilentlyContinue
    if ($null -ne $cmd) { return $cmd.Source }

    $fallback = "C:\Program Files\GitHub CLI\gh.exe"
    if (Test-Path -LiteralPath $fallback) { return $fallback }

    return $null
}

function Test-GhCliReady {
    param([scriptblock]$GhExecutor = $null)

    if ($null -ne $GhExecutor) {
        $authResult = & $GhExecutor @("auth", "status")
        if ($LASTEXITCODE -ne 0) {
            throw "GitHub CLI (gh) no autenticado. Ejecuta: gh auth login"
        }
        return $true
    }

    $ghExe = Resolve-GhExecutable
    if ($null -eq $ghExe) {
        throw "GitHub CLI (gh) no esta instalado o no esta en el PATH. Instala gh (https://cli.github.com/) y ejecuta 'gh auth login'."
    }

    $null = & $ghExe auth status 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "GitHub CLI (gh) no tiene sesion activa. Ejecuta 'gh auth login' para autenticar."
    }
    return $true
}

function Invoke-GhCli {
    param(
        [Parameter(Mandatory = $true)][string[]]$GhArgs,
        [scriptblock]$GhExecutor = $null
    )

    if ($null -ne $GhExecutor) {
        return (& $GhExecutor $GhArgs)
    }

    $ghExe = Resolve-GhExecutable
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $output = & $ghExe @GhArgs 2>&1
    $exitCode = $LASTEXITCODE
    $ErrorActionPreference = $prevPref
    if ($exitCode -ne 0) {
        $msg = ($output | Out-String).Trim()
        throw "Error ejecutando 'gh $($GhArgs -join ' ')': $msg"
    }
    return ($output | Out-String).Trim()
}

function Ensure-StandardLabels {
    param(
        [scriptblock]$GhExecutor = $null,
        [switch]$DryRunMode
    )

    $standardLabels = @(
        @{ Name = "sdd:feature"; Color = "1D76DB"; Desc = "Feature/Spec SDD" },
        @{ Name = "sdd:task"; Color = "0E8A16"; Desc = "Tarea atomica SDD" },
        @{ Name = "area:core"; Color = "5319E7"; Desc = "Logica pura RefCounted" },
        @{ Name = "area:adapters"; Color = "FBCA04"; Desc = "Adaptadores Godot 4" },
        @{ Name = "area:scenes"; Color = "D93F0B"; Desc = "Escenas y niveles .tscn" },
        @{ Name = "area:tooling"; Color = "C5DEF5"; Desc = "Herramientas y scripts CLI" }
    )

    $existingJson = Invoke-GhCli -GhArgs @("label", "list", "--limit", "100", "--json", "name") -GhExecutor $GhExecutor
    $existing = @()
    if (-not [string]::IsNullOrWhiteSpace($existingJson)) {
        $existing = ($existingJson | ConvertFrom-Json) | ForEach-Object { $_.name }
    }

    foreach ($lbl in $standardLabels) {
        if ($existing -contains $lbl.Name) { continue }
        if ($DryRunMode) {
            Write-Output "[DRY-RUN] Crearia etiqueta: $($lbl.Name)"
        } else {
            $null = Invoke-GhCli -GhArgs @("label", "create", $lbl.Name, "--color", $lbl.Color, "--description", $lbl.Desc) -GhExecutor $GhExecutor
        }
    }
}

function Ensure-Milestone {
    param(
        [Parameter(Mandatory = $true)][string]$Title,
        [string]$Description = "",
        [scriptblock]$GhExecutor = $null,
        [switch]$DryRunMode
    )

    $milestonesJson = Invoke-GhCli -GhArgs @("api", "repos/{owner}/{repo}/milestones?state=all&per_page=100") -GhExecutor $GhExecutor
    $milestones = @()
    if (-not [string]::IsNullOrWhiteSpace($milestonesJson)) {
        $parsed = $milestonesJson | ConvertFrom-Json
        if ($parsed -is [array]) { $milestones = $parsed } elseif ($null -ne $parsed) { $milestones = @($parsed) }
    }

    $found = $milestones | Where-Object { $_.title -eq $Title } | Select-Object -First 1
    if ($null -ne $found) {
        return $found.title
    }

    if ($DryRunMode) {
        Write-Output "[DRY-RUN] Crearia Milestone: $Title"
        return $Title
    }

    $null = Invoke-GhCli -GhArgs @(
        "api", "repos/{owner}/{repo}/milestones",
        "-X", "POST",
        "-f", "title=$Title",
        "-f", "description=$Description"
    ) -GhExecutor $GhExecutor

    return $Title
}

function Find-IssueByPrefix {
    param(
        [AllowEmptyCollection()][array]$Issues = @(),
        [Parameter(Mandatory = $true)][string]$IdPrefix
    )

    $tag = "[$IdPrefix]"
    return ($Issues | Where-Object { $null -ne $_.title -and $_.title.StartsWith($tag) } | Select-Object -First 1)
}

function Sync-RoadmapToGitHub {
    param(
        [Parameter(Mandatory = $true)][hashtable]$Roadmap,
        [scriptblock]$GhExecutor = $null,
        [switch]$DryRunMode
    )

    $null = Test-GhCliReady -GhExecutor $GhExecutor
    Ensure-StandardLabels -GhExecutor $GhExecutor -DryRunMode:$DryRunMode
    $milestoneTitle = Ensure-Milestone -Title $Roadmap.Milestone -Description $Roadmap.Objective -GhExecutor $GhExecutor -DryRunMode:$DryRunMode

    $issuesJson = Invoke-GhCli -GhArgs @("issue", "list", "--state", "all", "--limit", "500", "--json", "number,title,state") -GhExecutor $GhExecutor
    $existingIssues = @()
    if (-not [string]::IsNullOrWhiteSpace($issuesJson)) {
        $parsed = $issuesJson | ConvertFrom-Json
        if ($parsed -is [array]) { $existingIssues = $parsed } elseif ($null -ne $parsed) { $existingIssues = @($parsed) }
    }

    $summary = [ordered]@{
        Milestone       = $milestoneTitle
        FeaturesCreated = 0
        FeaturesSkipped = 0
        TasksCreated    = 0
        TasksSkipped    = 0
        TasksClosed     = 0
    }

    foreach ($feature in $Roadmap.Features) {
        $featureTitle = "[$($feature.Id)] $($feature.Title)"
        $existingFeature = Find-IssueByPrefix -Issues $existingIssues -IdPrefix $feature.Id
        $featureNumber = 0

        if ($null -ne $existingFeature) {
            $featureNumber = [int]$existingFeature.number
            $summary.FeaturesSkipped++
        } else {
            $taskChecklist = ($feature.Tasks | ForEach-Object { "- [ ] ``[$($_.Id)]`` $($_.Title)" }) -join "`n"
            $body = "$($feature.Description)`n`n### Tareas Atomicas`n$taskChecklist"
            $labelsArg = ($feature.Labels -join ",")

            if ($DryRunMode) {
                Write-Output "[DRY-RUN] Crearia Feature: $featureTitle (Milestone: $milestoneTitle, Labels: $labelsArg)"
                $featureNumber = 999
            } else {
                $createdUrl = Invoke-GhCli -GhArgs @(
                    "issue", "create",
                    "--title", $featureTitle,
                    "--body", $body,
                    "--milestone", $milestoneTitle,
                    "--label", $labelsArg
                ) -GhExecutor $GhExecutor
                if ($createdUrl -match '/(\d+)$') {
                    $featureNumber = [int]$Matches[1]
                }
            }
            $summary.FeaturesCreated++
        }

        foreach ($task in $feature.Tasks) {
            $taskTitle = "[$($task.Id)] $($task.Title)"
            $existingTask = Find-IssueByPrefix -Issues $existingIssues -IdPrefix $task.Id

            if ($null -ne $existingTask) {
                $summary.TasksSkipped++
                if ($task.Done -and $existingTask.state -eq "OPEN") {
                    if ($DryRunMode) {
                        Write-Output "[DRY-RUN] Cerraria Task #$($existingTask.number): $taskTitle"
                    } else {
                        $null = Invoke-GhCli -GhArgs @("issue", "close", "$($existingTask.number)", "--comment", "Completada en roadmap local.") -GhExecutor $GhExecutor
                    }
                    $summary.TasksClosed++
                }
                continue
            }

            $taskLabels = "sdd:task,$($task.AreaLabel)"
            $taskBody = @(
                "- **Parent Feature**: #$featureNumber ($($feature.Id))",
                "- **Archivo objetivo**: ``$($task.TargetFile)``",
                "- **Criterio de verificacion**: $($task.VerifyCmd)"
            ) -join "`n"

            if ($DryRunMode) {
                Write-Output "[DRY-RUN] Crearia Task: $taskTitle (Labels: $taskLabels)"
                if ($task.Done) { $summary.TasksClosed++ }
            } else {
                $createdTaskUrl = Invoke-GhCli -GhArgs @(
                    "issue", "create",
                    "--title", $taskTitle,
                    "--body", $taskBody,
                    "--milestone", $milestoneTitle,
                    "--label", $taskLabels
                ) -GhExecutor $GhExecutor
                if ($task.Done -and $createdTaskUrl -match '/(\d+)$') {
                    $newTaskNum = $Matches[1]
                    $null = Invoke-GhCli -GhArgs @("issue", "close", "$newTaskNum", "--comment", "Completada en roadmap local.") -GhExecutor $GhExecutor
                    $summary.TasksClosed++
                }
            }
            $summary.TasksCreated++
        }
    }

    return $summary
}

function Show-RoadmapStatus {
    param([Parameter(Mandatory = $true)][hashtable]$Roadmap)

    $total = 0
    $done = 0
    Write-Output "=== $($Roadmap.Milestone) ==="
    foreach ($f in $Roadmap.Features) {
        Write-Output "[$($f.Id)] $($f.Title)"
        foreach ($t in $f.Tasks) {
            $total++
            if ($t.Done) { $done++ }
            $mark = if ($t.Done) { "[x]" } else { "[ ]" }
            Write-Output "  $mark [$($t.Id)] $($t.Title)"
        }
    }
    Write-Output "Progreso local: $done / $total tareas atomicas completadas."
}

function Resolve-RoadmapFiles {
    param(
        [string]$RoadmapPath = "",
        [string]$RoadmapDir = "docs/roadmap"
    )

    if (-not [string]::IsNullOrWhiteSpace($RoadmapPath)) {
        if (-not (Test-Path -LiteralPath $RoadmapPath)) {
            throw "No se encontro el archivo de roadmap: $RoadmapPath"
        }
        return @($RoadmapPath)
    }

    if (-not (Test-Path -LiteralPath $RoadmapDir)) {
        throw "No existe el directorio de roadmaps: $RoadmapDir"
    }

    $files = Get-ChildItem -LiteralPath $RoadmapDir -Filter "hito_*.md" | Sort-Object Name | ForEach-Object { $_.FullName }
    if ($null -eq $files -or @($files).Count -eq 0) {
        throw "No se encontraron archivos 'hito_*.md' en $RoadmapDir"
    }
    return @($files)
}

if ($MyInvocation.InvocationName -ne '.') {
    $roadmapFiles = Resolve-RoadmapFiles -RoadmapPath $RoadmapPath

    foreach ($file in $roadmapFiles) {
        $roadmap = ConvertFrom-RoadmapMarkdown -Path $file

        if ($DryRun -or $Sync) {
            $result = Sync-RoadmapToGitHub -Roadmap $roadmap -DryRunMode:$DryRun
            Write-Output ("Resumen Sync -> Milestone: {0} | Features (+{1}/skip {2}) | Tasks (+{3}/skip {4}/closed {5})" -f `
                $result.Milestone, $result.FeaturesCreated, $result.FeaturesSkipped, `
                $result.TasksCreated, $result.TasksSkipped, $result.TasksClosed)
        } else {
            Show-RoadmapStatus -Roadmap $roadmap
        }
    }
    exit 0
}
