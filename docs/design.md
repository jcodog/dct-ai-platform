# What AI Platform Control is meant to do

**English** · [Deutsch](de/design.md) · [Français](fr/design.md) · [Español](es/design.md) · [简体中文](zh-CN/design.md) · [日本語](ja/design.md) · [한국어](ko/design.md) · [Svenska](sv/design.md) · [Suomi](fi/design.md) · [Deutsch (Schweiz)](de-CH/design.md) · [Afrikaans](af/design.md)

The goal is to make AI Platform an independent fourth workload alongside Mining, Projects and Cloud. The game should treat a rack assigned to AI Platform as doing that work, not as an idle Projects rack with a different label. A platform should use only the production you assign to it, and it runs on the best own model, as in the stock game.

## Workload assignment

- Offer one selector for all four workloads on a rack and in Agent Ops > Compute for a group. A rack should not appear assigned to another workload at the same time. Clear conflicts with active stock work and show pending transitions rather than claiming a rack was switched early.
- Let the player pick the model the platform runs on. All tokens of an assigned rack go to the platform. Show assigned racks, their output, what is used and real serving performance.
- Keep assignments across save reloads without silently changing unrelated racks. Since 0.4.0 AI Platform is a real rack mode. See [how it works](fourth-mode.md).

## Capacity, demand and idle racks

- Only online, eligible racks assigned to AI Platform contribute to serving capacity. Adding or removing a rack changes the ceiling, not customer demand. The selected model and available hardware should determine how much work those racks can serve.
- Keep the game's normal customer demand growth, even past that ceiling. Show demand, available capacity and actual serving separately. When demand exceeds capacity, show the shortfall and prompt the player to assign more racks. Do not clamp displayed demand to capacity, or quietly borrow capacity from unassigned racks.
- Use only as much assigned capacity as current demand needs. Unneeded racks stay assigned but idle and generate no tokens. At zero demand all assigned racks idle; as demand rises, available racks resume work. Apply the configured token split only to actual eligible production, never to idle or theoretical capacity. Unused capacity is not a token surplus to waste, bank or credit to the company.

State in the 0.3.4 experimental build: only assigned, running racks set the capacity, and nothing is borrowed from other racks or from the company. Unused output is neither stored nor credited. Still open: spare racks keep running instead of idling, the game limits its users to the capacity, and the page does not show a shortfall. There is no token split any more, because a rack works either for the company or for the platform.

## Token rules

A rack works either for the company or for the platform. All tokens of AI Platform racks go to the platform and none go directly to the company. All other racks work for the company as before. With five racks and two of them on AI Platform, three still supply the company. Unassigned production, bonuses and refunds should be unaffected. The platform uses only what its racks produce right now. There is no reserve: unused output is lost, and without platform racks the platform gets nothing. `platform.dll` keeps at most one second of output between two ticks, because the game pays in whole tokens. The platform's capacity follows the racks as well: on every production tick `platform.dll` sets it to their output, because the game's own limit counts only Projects racks. While routing is active, the stock slider is hidden and only its value stays.

## Co-op

The host runs the game, and mods on two PCs share nothing by themselves. The mod only uses what the game sends to guests anyway: the rack's mode and output, the list of models, and the platform's state with its capacity and the name of the model in use. So it needs no messages of its own.

- The code changes are active on every PC (`"multiplayer": "any"`). Guests need them for the menus. Counting, paying and capacity sit in functions that only run on the host.
- A guest's page asks with the game's own `ServerSetRackMode`. The host checks it like its own request. A refusal only shows the game's message. Requests go out five at a time, because the game closes a connection with too many reliable requests waiting.
- Only the host writes `_PlatformProbe_models.txt`. A guest reads the model's name from the platform's state and tells its own `platform.dll`, so that the game's screens show the same model.

## Models, saves and the Systems page

The game picks the platform's model itself (`0x4D931C0`): the own model with the highest quality, never the starter model. The active model (`ServerSetActiveModel`) only decides what new projects run on. In 0.3.0 a code change at `0x4D9323B` asks `platform.dll` first, so the player can pick any model. The save has no place for that, so `DCTMods/_PlatformProbe_models.txt` keeps it. Its key is made from the first own model, whose random luck value differs in every playthrough.

Assignments should survive a reload. There are no stored tokens to save.

Give AI Platform its own Company > Systems page. On a starter save with no trained model, no platform or no eligible racks, show what is missing and what the player can do next. When routing is unavailable, show why instead of hanging on Loading or repeating warnings. Opening, switching and scrolling the page should stay responsive on larger saves without background scans while it is hidden.

The page is built in `cards.lua` from plain UMG widgets, after the Compute page of the game. `company_panel.lua` keeps the side bar, the timer and the mouse. A page without `mount` still gets the table layout.
