AI Platform Control 0.3.4 warns in the game when it is off, so AI Platform racks are not lost by saving.

**Experimental prerelease.** Requires DCT ModKit 0.8.0 or newer. Use a backed-up test save. In co-op, everyone needs the same mod version and must approve its code changes in DCT Launcher. ModKit loads the bundled DLL automatically.

- New: if the mod is off when a save loads, the game shows a warning with the reason, for example a game update the mod does not support yet. Do not save then, or AI Platform racks become Projects racks.
- A rack demolished moments ago no longer gets a mode request.
- Same code changes and `platform.dll` as 0.3.3. Since 0.3.3:
- Updated for DataCenter Tycoon build 27393617. Version 0.3.2 does not load on this build.
- Added co-op for host and guests. Guests can assign or release racks; the host applies changes and chooses the model. Everyone needs the same mod version and must approve its code changes.
- Fixed group assignments in Agent Ops > Compute snapping back instead of switching to AI Platform.
- Fixed active platform rack screens saying "CLOUD". They now show "AI PLATFORM" with the matching icon and colour.
- Cloud continues to skip AI Platform racks. The build now checks that the loader and DLL agree before it packages.
- MajinBarx reported solo checks for rack output, capacity, reloads, group assignment and the rack label. The project team also reported successful co-op testing. This release remains experimental.

Spare racks still do not idle automatically, and unmet demand is not shown. Unused output is lost, not stored.
