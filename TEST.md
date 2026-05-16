# Test Scenarios

Run `.\scripts\test.ps1` first, then use this checklist in Roblox Studio with Rojo connected.

## Local Command Checks

- [ ] `.\scripts\lint.ps1` passes.
- [ ] `.\scripts\build.ps1` passes.
- [ ] `.\scripts\test.ps1` passes.

## Studio Setup

- [ ] Old generated parts and old scripts have been deleted or disabled in Studio.
- [ ] Rojo connects successfully.
- [ ] Pressing Play creates `Workspace.GeneratedObbyRunner`.
- [ ] Output includes a `[RunnerStage] Generated...` message.

## Stage 1

- [ ] Player spawns on the initial start pad.
- [ ] Player starts above the start pad/runway surface and can move immediately.
- [ ] Initial start pad is physically connected to the 3-lane runway.
- [ ] Autorun begins forward.
- [ ] Camera stays behind the runner during autorun.
- [ ] Roblox default movement controls select lanes left/right.
- [ ] Custom left/right touch buttons are not shown.
- [ ] Water bottles and bananas are visible above the lanes and do not look like flat horizontal lines.
- [ ] Picking up a water bottle does not block or stop the runner.
- [ ] Bananas are clearly visible and slowly spinning.
- [ ] Water bottles are tilted about 45 degrees left-to-right.
- [ ] Water bottles slowly spin.
- [ ] Spinning water bottles and bananas stay centered above their lanes and do not fly off the track.
- [ ] Collectibles increase the displayed coin total.
- [ ] Small top-right currency HUD shows the rounded-down total currency.
- [ ] Obstacles defeat the player on touch.
- [ ] At least one lane remains passable in each obstacle row.
- [ ] No water bottles or bananas appear before the first obstacle row of each stage.
- [ ] Side rails keep the player on the 3-lane path during autorun.
- [ ] Leaving or falling below the runway kills the player and respawns them at the current checkpoint.
- [ ] Running underneath an elevated runway section kills the player instead of continuing.

## Shop

- [ ] Top-right `Shop` button opens and closes the shop panel.
- [ ] Shop shows Super Speed, Super Jump, Safety Bubble, and Skip Stage.
- [ ] Shop item names/descriptions fit inside the panel without clipping.
- [ ] Buying without enough currency shows a failure message and does not grant the item.
- [ ] Buying Super Speed subtracts currency and temporarily increases run speed.
- [ ] Buying Super Jump subtracts currency and temporarily increases jump height.
- [ ] Buying Safety Bubble subtracts currency and blocks one obstacle/fall mistake.
- [ ] Buying Skip Stage subtracts currency and moves the player to the next checkpoint, not directly to the rainbow win platform.
- [ ] Water bottles and bananas feed the same spendable currency total.

## Between Stages

- [ ] Five plain stairs connect stage 1 to the inter-stage area.
- [ ] There is no gap between stage 1 runway, the 5 stairs, and the checkpoint platform.
- [ ] There is no gap between any checkpoint platform and the next stage runway.
- [ ] Between-stage stairs match the runway lane colors.
- [ ] Between-stage stairs have no slippery/death/safe trick effect.
- [ ] Reaching the inter-stage area updates the respawn checkpoint.
- [ ] Dying in stage 2 respawns the player at the inter-stage checkpoint.

## Later Stages

- [ ] The course generates 10 stages.
- [ ] Stages are about 5x longer than the earlier short prototype stages.
- [ ] Each later stage is slightly harder than the previous stage.
- [ ] Later stages contain continuous 90-degree curves without disconnected corner platforms.
- [ ] Autorun follows the curved path automatically.
- [ ] Obstacles and collectibles appear on curved sections too.
- [ ] Stage 2 collectibles are worth 1.1x stage 1 collectibles.
- [ ] Later stage collectible values continue increasing by 0.1 per stage.
- [ ] Displayed coin totals are rounded down to integers.

## Final Stairs And Rainbow

- [ ] Final long stairs appear only after stage 2.
- [ ] Blue final stairs slip/reset the player back.
- [ ] Purple final stairs defeat the player.
- [ ] Green poison-looking final stairs are safe.
- [ ] Rainbow platform is at the end of all stages.
- [ ] Rainbow platform is 5x larger than the earlier prototype.
- [ ] Reaching rainbow platform stops autorun and enables free movement.
- [ ] Jumping/falling off rainbow platform defeats the player and resets checkpoint to the initial stage 1 spawn.
