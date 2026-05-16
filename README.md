# Random Autorun Obby Runner

This repo contains a fully script-generated Roblox autorun obby runner.

## What Goes Where

- `src/ServerScriptService/RunnerStage.server.lua`
  - Generates the full 3-lane runner stage every time the server starts.
  - Creates random cute obstacles, floating water bottles/bananas, ten stages, checkpoint stairs, final trick stairs, and the rainbow success platform.
  - Keeps collectibles on the lanes only.
  - Makes each later stage slightly harder and 0.1x more rewarding.
  - Makes final blue stairs slip/reset the player, final purple sticky stairs defeat the player, and final green poison-looking stairs safe.

- `src/StarterPlayerScripts/RunnerClient.client.lua`
  - Runs the player forward.
  - Lets the player switch between the 3 lanes with default keyboard/gamepad/thumbstick-style movement input.
  - Keeps the camera behind the runner while autorun is enabled.
  - Stops autorun when the server says the rainbow platform was reached.

- `src/ReplicatedStorage/RunnerConfig.lua`
  - Shared lane, stage, reward, spawn, and path configuration used by both server and client.

## Manual Studio Setup

1. Delete all old generated parts and old scripts in Studio.
2. Run `rojo serve default.project.json` from this folder.
3. Connect the Rojo Studio plugin.
4. Press Play.

## Rojo

From this folder:

```powershell
.\scripts\run.ps1
```

Then connect Roblox Studio using the Rojo plugin. The synced scripts will recreate the stage at runtime.

## Commands

```powershell
.\scripts\run.ps1    # Rojo serve for Studio sync
.\scripts\build.ps1  # Build build.rbxlx
.\scripts\lint.ps1   # Luau parse check
.\scripts\test.ps1   # Lint + build
```

## Starter Shop Balance

The shop uses the same soft currency earned from water bottles and bananas. Current starter items:

- `Super Speed` - `$35`, 25% faster for 45 seconds.
- `Super Jump` - `$40`, higher jump for 60 seconds.
- `Safety Bubble` - `$55`, blocks one mistake and returns the player to their checkpoint.
- `Skip Stage` - `$95`, skips to the next checkpoint but never directly to the rainbow win platform.

These prices are intentionally reachable through play, but high enough that collecting rewards and replaying sections still matters. Robux products can later mirror these effects or sell currency bundles without changing the basic free-to-play loop.

## Test Checklist

Open the Roblox Studio Output window while testing. You should see `[RunnerStage]` messages.

1. When Play starts, `Workspace > GeneratedObbyRunner` appears.
2. The player spawns on the yellow start pad and autoruns forward.
3. Lane controls move between the blue, mint, and lavender lanes.
4. Water bottles and bananas appear only on lanes and increment `leaderstats.Coins`.
5. Shop purchases spend the same rounded-down currency total.
6. Cute random obstacles defeat the player when touched.
7. The 5 stairs between stage 1 and 2 are plain lane-colored stairs.
8. Reaching the between-stage platform updates the respawn checkpoint.
9. Later stages have continuous 90-degree curves and autorun follows the path.
10. Final blue stairs reset/slip the player back.
11. Final purple sticky stairs defeat the player.
12. Final green poison-looking stairs can be climbed.
13. The large rainbow platform prints `Success! Autorun stopped` and normal controls work.

If autorun does not stop, there is almost certainly another old `LocalScript` still moving the player.
