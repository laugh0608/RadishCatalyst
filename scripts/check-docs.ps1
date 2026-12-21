[CmdletBinding()]
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

$ErrorActionPreference = "Stop"

function Get-DocFiles {
    Get-ChildItem -Path (Join-Path $RepoRoot "docs") -Recurse -File -Filter "*.md" |
        ForEach-Object { [System.IO.Path]::GetRelativePath($RepoRoot, $_.FullName).Replace("\", "/") } |
        Sort-Object
}

function Get-DocKind([string]$RelativePath) {
    if (
        $RelativePath -eq "docs/README.md" -or
        $RelativePath -eq "docs/planning/current.md" -or
        $RelativePath -eq "docs/planning/daily-start.md" -or
        $RelativePath -match "^docs/.+/README\.md$"
    ) {
        return "entry"
    }

    if ($RelativePath -match "^docs/archive/") {
        return "archive"
    }

    if ($RelativePath -match "^docs/devlogs/") {
        return "devlog"
    }

    if ($RelativePath -match "^docs/reference/") {
        return "reference"
    }

    return "active"
}

function Get-LineCount([string]$Content) {
    if ([string]::IsNullOrEmpty($Content)) {
        return 0
    }

    $lineCount = ($Content -split "`n").Count
    if ($Content.EndsWith("`n")) {
        $lineCount -= 1
    }

    return $lineCount
}

$validMaintenance = @("frozen", "living", "normative")
$validStatus = @("open", "partial", "done", "blocked", "closed")
$statusRequiringNote = @("partial", "blocked")

function Test-Frontmatter(
    [string]$RelativePath,
    [string]$Content,
    [System.Collections.Generic.List[string]]$Errors
) {
    $normalized = $Content -replace "`r`n", "`n"
    if (-not $normalized.StartsWith("---`n")) {
        return
    }

    $lines = $normalized -split "`n"
    $endIndex = -1
    for ($i = 1; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -eq "---") {
            $endIndex = $i
            break
        }
    }

    if ($endIndex -lt 0) {
        return
    }

    $fields = [System.Collections.Generic.Dictionary[string, string]]::new([System.StringComparer]::Ordinal)
    for ($i = 1; $i -lt $endIndex; $i++) {
        $rawLine = $lines[$i]
        $stripped = $rawLine.Trim()
        if ([string]::IsNullOrEmpty($stripped) -or $stripped.StartsWith("#")) {
            continue
        }

        $colonIndex = $rawLine.IndexOf(":")
        if ($colonIndex -lt 0 -or [char]::IsWhiteSpace($rawLine[0])) {
            continue
        }

        $key = $rawLine.Substring(0, $colonIndex).Trim()
        $value = $rawLine.Substring($colonIndex + 1).Trim()
        if ($value.Length -ge 2 -and $value[0] -eq $value[$value.Length - 1] -and ($value[0] -eq [char]"'" -or $value[0] -eq [char]'"')) {
            $value = $value.Substring(1, $value.Length - 2).Trim()
        }

        $fields[$key] = $value
    }

    if ($fields.ContainsKey("maintenance") -and ($validMaintenance -cnotcontains $fields["maintenance"])) {
        $Errors.Add("${RelativePath}: invalid frontmatter maintenance '$($fields["maintenance"])'; expected one of frozen, living, normative")
    }

    if ($fields.ContainsKey("status") -and ($validStatus -cnotcontains $fields["status"])) {
        $Errors.Add("${RelativePath}: invalid frontmatter status '$($fields["status"])'; expected one of blocked, closed, done, open, partial")
    }

    if ($fields.ContainsKey("status") -and ($statusRequiringNote -ccontains $fields["status"]) -and (-not $fields.ContainsKey("statusNote") -or [string]::IsNullOrEmpty($fields["statusNote"]))) {
        $Errors.Add("${RelativePath}: frontmatter status '$($fields["status"])' requires a non-empty statusNote")
    }

    if ($fields.ContainsKey("statusNote")) {
        if (-not $fields.ContainsKey("status")) {
            $Errors.Add("${RelativePath}: frontmatter statusNote requires status")
        }

        if ([string]::IsNullOrEmpty($fields["statusNote"])) {
            $Errors.Add("${RelativePath}: frontmatter statusNote must not be empty")
        }
    }

    if ($fields.ContainsKey("authority") -and ($fields["authority"] -cne "reference")) {
        $Errors.Add("${RelativePath}: invalid frontmatter authority '$($fields["authority"])'; expected 'reference'")
    }
}

$errors = [System.Collections.Generic.List[string]]::new()
$warnings = [System.Collections.Generic.List[string]]::new()
$claudePointer = [System.Text.Encoding]::UTF8.GetBytes("# Claude Code Entry`n`nSee @AGENTS.md`n")

$agentsPath = Join-Path $RepoRoot "AGENTS.md"
if (-not (Test-Path -LiteralPath $agentsPath -PathType Leaf)) {
    $errors.Add("missing Agent root entry: AGENTS.md")
}
else {
    $raw = [System.IO.File]::ReadAllBytes($agentsPath)
    $content = [System.Text.Encoding]::UTF8.GetString($raw)
    $lineCount = Get-LineCount $content
    if ($lineCount -gt 300) {
        $errors.Add("AGENTS.md: Agent root entry has ${lineCount} lines, over 300 line hard limit")
    }
    elseif ($lineCount -gt 180) {
        $warnings.Add("AGENTS.md: Agent root entry has ${lineCount} lines, over 180 line soft limit; move task-specific detail into docs")
    }

    $byteCount = $raw.Length
    if ($byteCount -gt 20480) {
        $errors.Add("AGENTS.md: Agent root entry is ${byteCount} bytes, over 20480 byte hard limit")
    }

    if (($content -split "`n", 4).Count -lt 4) {
        $errors.Add("AGENTS.md: Agent root entry must have a title, blank line, intro line, and shared body")
    }
}

$claudePath = Join-Path $RepoRoot "CLAUDE.md"
if (-not (Test-Path -LiteralPath $claudePath -PathType Leaf)) {
    $errors.Add("missing Agent root entry: CLAUDE.md")
}
else {
    $claudeRaw = [System.IO.File]::ReadAllBytes($claudePath)
    if (-not [System.Collections.StructuralComparisons]::StructuralEqualityComparer.Equals($claudeRaw, $claudePointer)) {
        $errors.Add("CLAUDE.md must match the @AGENTS.md pointer template")
    }
}

$standardsPath = Join-Path (Join-Path $RepoRoot "docs") "STANDARDS.md"
if (-not (Test-Path -LiteralPath $standardsPath -PathType Leaf)) {
    $errors.Add("missing required documentation standard: docs/STANDARDS.md")
}

if (Test-Path -LiteralPath (Join-Path $RepoRoot "docs") -PathType Container) {
foreach ($relativePath in Get-DocFiles) {
    $fullPath = Join-Path $RepoRoot $relativePath
    $content = [System.IO.File]::ReadAllText($fullPath)
    $lineCount = Get-LineCount $content
    $charCount = $content.Length
    $docKind = Get-DocKind $relativePath

    Test-Frontmatter -RelativePath $relativePath -Content $content -Errors $errors

    switch ($docKind) {
        "entry" {
            if ($lineCount -gt 120) {
                $errors.Add("${relativePath}: entry document has ${lineCount} lines, over 120 line hard limit")
            }

            if ($charCount -gt 6000) {
                $warnings.Add("${relativePath}: entry document has ${charCount} chars, over 6000 char budget; trim detail or link to source documents")
            }
        }
        "active" {
            if ($lineCount -gt 280) {
                $warnings.Add("${relativePath}: active document has ${lineCount} lines, over 280 line soft limit; split into overview and child documents")
            }
        }
        "devlog" {
            if ($lineCount -gt 350) {
                $warnings.Add("${relativePath}: development log has ${lineCount} lines, over 350 line soft limit; tighten the summary or split long retrospectives")
            }
        }
        "reference" {
            if ($lineCount -gt 350) {
                $warnings.Add("${relativePath}: reference document has ${lineCount} lines, over 350 line soft limit; split by topic or move raw material to archive")
            }
        }
        default {
        }
    }
}
}

if ($warnings.Count -gt 0) {
    Write-Warning "Documentation budget warnings:"
    $warnings | ForEach-Object { Write-Warning $_ }
}

if ($errors.Count -gt 0) {
    $errors | ForEach-Object { Write-Error $_ }
    exit 1
}

if ($warnings.Count -gt 0) {
    Write-Host "Documentation budget check passed with warnings."
}
else {
    Write-Host "Documentation budget check passed."
}
