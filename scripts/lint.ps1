$ErrorActionPreference = "Stop"

function Get-LuauCompile {
	$cmd = Get-Command luau-compile -ErrorAction SilentlyContinue
	if ($cmd) {
		return $cmd.Source
	}

	$local = Join-Path $env:LOCALAPPDATA "Programs\Luau\luau-compile.exe"
	if (Test-Path $local) {
		return $local
	}

	throw "luau-compile was not found. Install Luau or add it to PATH."
}

$luauCompile = Get-LuauCompile

Push-Location (Split-Path -Parent $PSScriptRoot)
try {
	& $luauCompile --only-parse `
		src\ServerScriptService\RunnerStage.server.lua `
		src\StarterPlayerScripts\RunnerClient.client.lua
} finally {
	Pop-Location
}
