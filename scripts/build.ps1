$ErrorActionPreference = "Stop"

Push-Location (Split-Path -Parent $PSScriptRoot)
try {
	rojo build default.project.json -o build.rbxlx
} finally {
	Pop-Location
}
