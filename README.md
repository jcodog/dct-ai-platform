# AI Platform Control

**English** · [Deutsch](docs/de/README.md) · [Français](docs/fr/README.md) · [Español](docs/es/README.md) · [简体中文](docs/zh-CN/README.md) · [日本語](docs/ja/README.md) · [한국어](docs/ko/README.md) · [Svenska](docs/sv/README.md) · [Suomi](docs/fi/README.md) · [Deutsch (Schweiz)](docs/de-CH/README.md) · [Afrikaans](docs/af/README.md)

AI Platform Control is an experimental DataCenter Tycoon gameplay mod by JCoNet LTD. The goal is to make AI Platform an independent fourth workload alongside Projects, Mining and Cloud, selectable in both the rack and group mode controls. Assign racks or groups and send all tokens of those racks to the platform. The platform should serve from that output without spending company tokens or counting the same production twice.

Planned: only online, assigned racks set AI Platform’s serving capacity. Normal customer demand can grow past that limit. The platform should show unmet demand and prompt you to assign more racks. Spare racks should stay idle and generate no tokens while their capacity isn’t needed.

[Experimental releases](https://github.com/jcodog/dct-ai-platform/releases) | [What we're building](docs/design.md) | [Setup and safe testing](docs/player-guide.md) | [Roadmap and acceptance checks](docs/roadmap.md) | [Maintainer guide](docs/releases.md)

## Before you install

- The mod changes game code in memory. It lets racks use a fourth mode, sends all their tokens to the platform instead of the company, keeps Cloud from taking them, and **replaces the platform's payment from company tokens** with the live output of its racks. Output that customers do not need right now is lost; nothing is stored. While the mod is active, a platform without assigned racks gets no tokens.
- It only works on game build **27393617**. After a game update it stays off until a new version of the mod is released.
- Approve code changes in the launcher. ModKit automatically loads the DLL of an enabled mod, so only enable mods you trust. See [setup](docs/player-guide.md).
- Without the mod, AI Platform racks are normal Projects racks again. [Release them before you remove the mod](docs/player-guide.md#remove-the-mod).

## Status

| Area | State |
| --- | --- |
| Four-choice selectors | The game's own mode selectors in the rack menu and in Agent Ops > Compute have AI Platform as a fourth choice. Both still need a check in the game |
| Independent fourth workload | Implemented in 0.3.0 as a real rack mode. A [lab test](docs/fourth-mode.md) confirmed the mode itself in the game: the rack runs, the company earns nothing from it, and it survives a reload. The contributor verified token credits and reloads on development builds. A Cloud contract took another rack and left the AI Platform racks alone |
| Company > Systems > AI Platform | Implemented. Starter-room empty states, larger-save responsiveness and clean navigation are still open for live testing |
| Model selection and serving | The game always serves the platform with the best own model. With the mod the player can pick another one. In game, the choice was applied, stored and kept after a restart. Its effect on revenue has not been measured yet |
| Per-rack routing and separate platform spending | Implemented in a build-specific DLL; automated tests passed. Real token flow, stock serving and revenue still need verification |
| Demand beyond the racks, idle spare racks | Open. Unused output is never credited or stored, but the racks keep running, and the game still keeps no more users than the capacity allows |
| Save and reload | The game saves the mode with each rack. The mod only saves the chosen model, in `DCTMods/_PlatformProbe_models.txt` |
| Co-op | Added in 0.3.3. The project team reported successful co-op testing; the build is still experimental. [What each player can do](docs/player-guide.md#co-op) |
| Catalogue listing | Approval for this gameplay build is not verified |

The 0.3.4 Windows ZIP requires [DCT ModKit 0.8.0](https://github.com/ModworksDCT/DCTModKit/releases/tag/v0.8.0) or newer. It replaces the older read-only AI Token Diagnostics build under the same `PlatformProbe` ID. [How the two builds differ](docs/player-guide.md#older-diagnostics-builds)

Both projects are experimental. A published ZIP and passing automated tests do not mean that the gameplay, performance or multiplayer checks have passed. GitHub releases are separate from DCT Launcher catalogue approval.
