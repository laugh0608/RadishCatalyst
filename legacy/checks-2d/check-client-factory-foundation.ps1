[CmdletBinding()]
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path,
    [string]$GodotExe = ""
)

$ErrorActionPreference = "Stop"
. (Join-Path $RepoRoot "scripts/Resolve-GodotExe.ps1")
$GodotExe = Resolve-GodotExe -GodotExe $GodotExe
$clientRoot = Join-Path $RepoRoot "legacy/client-demo"
$recordRoot = Join-Path $RepoRoot "tools/runtime-intake/check-runs/factory-foundation-v1"
New-Item -ItemType Directory -Force -Path $recordRoot | Out-Null

foreach ($name in @("state", "save", "clock", "view_state", "power", "range_power", "first_journey", "discovery", "statistics", "device_interaction", "routing", "admission", "expansion", "energy", "standby")) {
    $scriptPath = Join-Path $clientRoot "scripts/checks/factory_${name}_check.gd"
    $logPath = Join-Path $recordRoot "powershell-${name}.log"
    & $GodotExe --headless --path $clientRoot --script $scriptPath --no-header --log-file $logPath
    if ($LASTEXITCODE -ne 0) {
        throw "Factory $name check exited with $LASTEXITCODE."
    }
    $errors = @(Get-Content -LiteralPath $logPath | Where-Object {
        $_ -match "^(SCRIPT ERROR|ERROR:)" -and $_ -notmatch 'Condition "ret != noErr"'
    })
    if ($errors.Count -gt 0) {
        throw ("Factory $name check reported errors: " + ($errors -join [Environment]::NewLine))
    }
}
Write-Host "Factory state, save, clock, view state, power, range power, first journey, discovery, statistics, device interaction, routing, admission, expansion, energy and standby checks passed."
