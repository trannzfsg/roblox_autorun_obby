$ErrorActionPreference = "Stop"

Push-Location (Split-Path -Parent $PSScriptRoot)
try {
	rojo serve default.project.json
} finally {
	Pop-Location
}
