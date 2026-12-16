# AI Platform Control changelog

## 0.3.4

- Requires DCT ModKit 0.8.0 or newer.
- When the mod is off after a save loads, the game shows a warning with the reason: code changes not approved, `platform.dll` not loaded, or a game version the mod does not support yet. The host also learns that saving now turns AI Platform racks into Projects racks. Before, this was only written to UE4SS.log.
- A rack demolished moments ago is no longer sent a mode request. UE4SS still treats such racks as valid for up to a minute; the mod now asks the engine as well.
- The code approval is read through ModKit's `DCT.patch_state()` instead of the approval file.
- `platform.dll` and the code changes are the same as in 0.3.3.

## 0.3.3

- Updated for DataCenter Tycoon build 27393617. Version 0.3.2 does not load on this build.
- Added co-op for host and guests. Guests can assign or release racks; the host applies changes and chooses the model. Everyone needs the same mod version and must approve its code changes.
- Fixed group assignments in Agent Ops > Compute snapping back instead of switching to AI Platform.
- Fixed active platform rack screens saying "CLOUD". They now show "AI PLATFORM" with the matching icon and colour.
- Cloud continues to skip AI Platform racks. The build now checks that the loader and DLL agree before it packages.
- MajinBarx reported solo checks for rack output, capacity, reloads, group assignment and the rack label. The project team also reported successful co-op testing. This release remains experimental.

## 0.3.2

- Requires DCT ModKit 0.5.4 or newer. Enabled DLLs load automatically; code patches still require approval.
- No gameplay changes.

## 0.3.1

- Requires DCT ModKit 0.5.3 or newer. No gameplay changes.

## 0.3.0

- Adds a native fourth rack mode, capacity from assigned racks, and a model choice that survives restart.
- Assigned racks route all output to the platform; there is no percentage split or reserve in this experimental build.
- Spare-rack idling and reporting demand above capacity are still open.

### Fork development history

The entries below use the contributor's test-build numbers, not upstream release versions.

#### Fork 0.7.6

- You can pick the model your AI platform runs on: use the arrows in the Model tile of Company > Systems > AI Platform. Every trained model and the starter model can be chosen. A weaker model brings fewer users and less money.
- The best model stays the default, and a better one takes over by itself. If you pick another one, it stays until you change it, also after loading. The model for new projects is not touched.
- Fixed the text in the Assign and Release buttons, which sat in the top left corner.
- One more code change, and a new platform.dll: it needs a new line in `DCTMods/dll_mods.txt`.

#### Fork 0.7.5

- Company > Systems > AI Platform now looks like the game's own pages: tiles for rack output, used and unused tokens and the model, then one card for racks and one for rack groups side by side. Every entry has its own Assign or Release button.
- The entry in the side bar uses the game's blue marker instead of yellow text. Leaving the page gives the game's entry its own colours back.
- Colours and sizes come from the game's style through the ModKit's `DCT.ui`, with built-in values for a ModKit without it.
- platform.dll is unchanged, so its approval stays valid.

#### Fork 0.7.4

- Removed the model choice from Company > Systems > AI Platform. It never changed the platform: the game always serves it with your best own model, and the choice only set the model for new projects. The page now shows the model the platform really uses.
- platform.dll is unchanged, so its approval stays valid.

#### Fork 0.7.3

- The rack menu uses the game's own mode selector, with AI Platform as a fourth choice. The mod's four buttons are gone.
- The capacity is no longer greyed out when no rack works on Projects, and the slider's track is really hidden.
- Three new code changes and a new platform.dll: the line in DCTMods/dll_mods.txt has to be replaced.

#### Fork 0.7.2

- Agent Ops > Compute shows the game's own group list again. Its mode selector has AI Platform as a fourth choice, and it no longer counts AI Platform racks as Cloud.
- Removed the mod's model and output bar from Agent Ops > AI platform. Both are still in Company > Systems > AI Platform.
- The capacity is the game's own value in its usual place. Its "% of production" note is hidden, because it left out the platform racks.
- Four new code changes and a new platform.dll: the line in DCTMods/dll_mods.txt has to be replaced.

#### Fork 0.7.1

- The platform section in Agent Ops shows the capacity as a number where the slider used to be, for example "258 tok/s".

#### Fork 0.7.0

- The platform's capacity now always equals the output of its racks, and the game's capacity slider is hidden. Its limit counted only Projects racks, so a platform could be stuck at 0 and lose all its users.
- New platform.dll: the line in DCTMods/dll_mods.txt has to be replaced.

#### Fork 0.6.0

- The platform has no reserve any more. It uses what its racks produce right now, and unused output is lost. Tokens saved up with older versions are not used.
- The AI Platform page shows what the racks supply, what customers use and what is unused.
- The mod no longer writes DCTMods/_PlatformProbe_reserve.txt. You can delete the file.
- New platform.dll: the line in DCTMods/dll_mods.txt has to be replaced.

#### Fork 0.5.1

- Needs ModKit 0.5.2. Older versions can start timers while this mod applies its code changes, and both would use ModKit's patch helper at once.

#### Fork 0.5.0

- AI Platform racks now give all their tokens to the platform and none directly to the company. The percentage setting is gone.
- New platform.dll: the line in DCTMods/dll_mods.txt has to be replaced.

#### Fork 0.4.2

- Fixed: AI Platform racks could turn into Projects racks when a save was opened right after the game started. The code changes are now active before a save can load.

#### Fork 0.4.1

- Fixed: rack names got another "AI 050" with every reload. The game removes [ ] and % from names on load, so the mod no longer keeps anything in them. Rename affected racks once.
- The share applies to all AI Platform racks and is restored with the reserve.
- New platform.dll: the line in DCTMods/dll_mods.txt has to be replaced.

#### Fork 0.4.0

- AI Platform is now a real fourth rack mode instead of a pinned, idle Projects rack. Racks switch directly from Projects, Mining or Cloud, and finish a running project first.
- Cloud contracts no longer take AI Platform racks.
- New code changes and a new platform.dll: the line in DCTMods/dll_mods.txt has to be replaced.

#### Fork 0.3.0

- The reserve and spent counters survive saving, loading and restarts.
- Fixed the rack menu on build 27358307 ("Unsupported mode layout: GridPanel"). A failed layout no longer builds new widgets twice per second.
- platform.dll is loaded through DCT.dll and needs its line in DCTMods/dll_mods.txt. Needs ModKit 0.5.0.
- New: release all racks at once.
- Releases come from version tags, with checksums. `tools/pack.py --verify` compares a release with the source.

## 0.1.4

The panel shows balance, observed rack production and the most recent trace. It does not route racks, change models or create a separate token pool.

# PlatformProbe changelog

## 0.1.3

- Adds launcher controls for the token-trace duration and detailed credit log limit. Still read-only.

## 0.1.2

- Name the developer build AI Platform Control Diagnostics and keep the installed mod ID for upgrades.
- Capture passive changes to CompanyTokens alongside reflected calls and rack TPS for 15 seconds. No game values are changed.

## 0.1.1

- Ctrl+F2 toggles a read-only token-credit trace. Ctrl+F3 records reflected platform and rack state.
- Developer diagnostic only. Does not add a rack mode, change tokens or write saves.
