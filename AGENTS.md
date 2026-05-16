# AGENTS.md

Guidance for coding agents working in this Roblox/Rojo project.

## Working Principles

1. Always add requested work to `TODO.md` before implementation starts.
2. When a task is completed, move it from `TODO.md` to `TODO_COMPLETED.md` with a short summary and date.
3. Keep uncompleted or blocked work in `TODO.md`.
4. Plan before implementing, then quickly challenge the plan for missing product, architecture, and testing risks.
5. Verify changes before marking them done. For Roblox work, at minimum run the local scripts below and then test in Roblox Studio through Rojo.
6. Add clear debug output for gameplay systems that are difficult to inspect visually.
7. Keep gameplay scripts deterministic enough to debug, while preserving random generation where product requirements call for it.
8. Prefer source-controlled Rojo files as the source of truth. Studio should receive scripts from the repo, not become the only copy.
9. If Studio behavior disagrees with expectations, first check for old scripts still present in `ServerScriptService`, `StarterPlayerScripts`, `Workspace`, or character/player script containers.

## Project Commands

Run these from the repository root.

### Run / Sync To Studio

```powershell
.\scripts\run.ps1
```

This runs:

```powershell
rojo serve default.project.json
```

Leave it running, then connect from the Rojo Studio plugin.

### Build

```powershell
.\scripts\build.ps1
```

This validates the Rojo project and writes `build.rbxlx`.

### Lint / Parse

```powershell
.\scripts\lint.ps1
```

This runs Luau parser checks with `luau-compile --only-parse`.

### Test

```powershell
.\scripts\test.ps1
```

This runs lint plus Rojo build. Gameplay still needs a Studio Play test using `TEST.md`.

## Architecture

- `src/ServerScriptService/RunnerStage.server.lua` generates the map and owns server-side gameplay outcomes.
- `src/StarterPlayerScripts/RunnerClient.client.lua` owns autorun movement, lane control, and camera behavior.
- `ReplicatedStorage.Remotes.AutoRunControl` is the server-to-client control channel.
- Generated runtime objects appear under `Workspace.GeneratedObbyRunner`.

## Manual Studio Verification

Use `TEST.md` as the main checklist. Keep the Roblox Studio Output window open and look for `[RunnerStage]` messages.
