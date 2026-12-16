# Use AI Platform Control

**English** · [Deutsch](de/player-guide.md) · [Français](fr/player-guide.md) · [Español](es/player-guide.md) · [简体中文](zh-CN/player-guide.md) · [日本語](ja/player-guide.md) · [한국어](ko/player-guide.md) · [Svenska](sv/player-guide.md) · [Suomi](fi/player-guide.md) · [Deutsch (Schweiz)](de-CH/player-guide.md) · [Afrikaans](af/player-guide.md)

Use a disposable save. The 0.3.4 Windows ZIP targets DataCenter Tycoon build **27393617** and requires [DCT ModKit 0.8.0](https://github.com/ModworksDCT/DCTModKit/releases/tag/v0.8.0) or newer with UE4SS.

1. Back up your saves and close the game. Find AI Platform Control under **Get mods** in DCT Launcher, or import the newest `PlatformProbe-v<version>.zip` from [GitHub Releases](https://github.com/jcodog/dct-ai-platform/releases) into DCT Launcher. This replaces AI Token Diagnostics. The DLL is already bundled.
2. Enable the mod and approve its code changes in the launcher. ModKit loads the bundled DLL automatically for an enabled mod. Only enable mods you trust. Restart the game. Open Company > Systems > AI Platform. The platform runs on your best own model. Use the arrows in the Model tile to pick another one. The model you pick in the Model Lab is for new projects.
3. Assign an idle rack or group there, or use **AI Platform** in the rack **Mode** or **Agent Ops > Compute** selector. The rack **Group** control still handles membership. A rack finishes its running project before it switches. Pick a stock mode to cancel or release an assignment.
4. Run the platform with customer demand. Compare **From racks**, **Used** and **Unused** on the AI Platform page. The log message `Verified live rack mode, token routing and platform payment instructions` is a readiness check, not proof of correct accounting on your save.

All tokens of an AI Platform rack go to the platform, none go directly to the company. The other racks work for the company as before. There is no reserve: what customers do not need right now is lost. The platform's capacity always equals the output of these racks, and the platform section in Agent Ops shows that value without the slider. After you remove the mod, set it again. If **Unused** stays high, switch a rack back to Projects. If customers need more than the racks supply, assign another one. If routing is unavailable, do not treat the stock controls as proof that the mod is working.

## Co-op

The project team reported that co-op works. Use a copy of your save for this experimental build.

- Every player needs the mod in the same version, DCT ModKit 0.8.0 or newer, and the approval for its code changes. The ModKit does not compare versions between players.
- The host runs the platform: rack output, payment, capacity and saving.
- Guests can assign and release racks in the rack menu, in Agent Ops > Compute and in Company > Systems > AI Platform. The page shows "Waiting for the host" until the host has switched the racks.
- Only the host picks the model. Guests see which one is in use.
- If the page says that the host did not switch a rack, compare the mod versions and check on the host's PC that the code changes are approved.

## Update from a build that marked rack names

Earlier builds wrote a label into the rack name, and the game damages it on load. A rack can now be called `AI 050 Node` or `AI 050 AI 050 Node`. Rename it in its rack menu. If an earlier build left racks pinned in Projects, unpin them and set their mode to AI Platform.

## Remove the mod

1. Load every save that uses the mod. Open Company > Systems > AI Platform and select **Release all**. Save the game.
2. Close the game, then disable or remove the mod. Remove its entry from `DCTMods/code_patches.txt` if it remains. An old DLL approval entry is ignored by ModKit 0.5.4. Also delete `DCTMods/_PlatformProbe_models.txt`. Earlier development builds may also have left `DCTMods/_PlatformProbe_reserve.txt`, which you can delete.

If the mod is already gone, or off after a game update, the racks work as normal Projects racks. To use them for AI Platform again, set their mode again. Without the mod the platform pays from company tokens again.

## Limits

- Only game build 27393617. On any other build the DLL refuses to start and the game code stays unchanged. The game then shows a warning when a save loads: do not save that save until the mod supports the new build, or its AI Platform racks become Projects racks.
- Live co-op was reported working. See [Co-op](#co-op).
- Ctrl+F7 in ModKit turns the code changes off until the next restart. Until then, AI Platform racks produce for nobody.
- Some game screens know only three modes. The totals at the top of Agent Ops > Compute show AI Platform racks as stalled or idle. A group with AI Platform and other racks shows "Mixed".
- You cannot use an AI Platform rack for Cloud contracts. Switch its mode first.

## Older diagnostics builds

The older AI Token Diagnostics build is read-only. Ctrl+F2 starts or stops a trace; its optional Company page is off by default. Ctrl+F3 writes a snapshot to UE4SS.log. The trace reports observed credits by source, not rack identity. A balance change without an observed event does not prove a rack credit. Install only one build at a time; they share the `PlatformProbe` ID.
