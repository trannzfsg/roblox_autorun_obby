$ErrorActionPreference = "Stop"

Push-Location (Split-Path -Parent $PSScriptRoot)
try {
	& .\scripts\lint.ps1
	& .\scripts\build.ps1
} finally {
	Pop-Location
}
