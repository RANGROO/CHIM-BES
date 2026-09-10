# CHIM-BES

CHIM server plugin plus a Skyrim patch for Breakable Equipment System.

Followers and the player send an `infoaction` when their gear breaks. Enemies are ignored.

- **Combat banter** — NPCs can mention their own ruined piece (and the player's, if it broke) during fight chatter.
- **After battle** — a follower can make one short line when combat ends, like "We won... but my boots were destroyed!"

## What players install

1. **Skyrim patch** (`BES-CHIM-Patch.zip`) — Papyrus overrides plus a bundled server plugin under `CHIM/server-plugins/CHIM-BES/`.
2. **CHIM server plugin** (`CHIM-BES.tar.gz`) — for the CHIM plugin manager, or auto-installed from the Skyrim zip on game start.

Load the Skyrim patch **below** Breakable Equipment System and `AIAgent`.

Open the CHIM-BES plugin page and leave both comment toggles on (default).

## Build release archives

```powershell
.\scripts\build-release.ps1
```

Output in `release/`:

- `CHIM-BES.tar.gz` / `CHIM-BES.tar`
- `BES-CHIM-Patch.zip`
- `CHIM-BES/<version>.dwpkg` (bundled inside the Skyrim zip)

## GitHub release

1. Update the version in `manifest.json` and `dwemer-package.json`, then push.
2. Create a GitHub release whose tag matches that version, such as `1.0.0`.
3. The package workflow attaches `CHIM-BES.tar.gz`, `CHIM-BES.tar`, and `BES-CHIM-Patch.zip`.

Asset names must match exactly. The installer looks for `CHIM-BES.tar.gz`.

## Requirements

Breakable Equipment System, SKSE, CHIM (`AIAgent.esp`).
