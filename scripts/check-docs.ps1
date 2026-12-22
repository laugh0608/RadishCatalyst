[CmdletBinding()]
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path,
    [string]$BaseRef
)

$ErrorActionPreference = "Stop"
$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) {
    $python = Get-Command python3 -ErrorAction SilentlyContinue
}
if (-not $python) {
    throw "Python 3 is required to run documentation checks."
}

$arguments = @((Join-Path $PSScriptRoot "check-docs.py"), $RepoRoot)
if ($BaseRef) {
    $arguments += @("--base-ref", $BaseRef)
}

& $python.Source @arguments
exit $LASTEXITCODE
