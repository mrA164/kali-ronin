# AGENTS.md

Rules for contributors and AI agents working on this repository.

## Project

kali-ronin: a desktop shell for Kali Linux on niri. Quickshell (QML) for the
UI, shell scripts for glue, matugen for palette generation.

## Licensing rules

- The project is MIT. Do not copy code from GPL or copyleft projects
  (Noctalia is MIT, iNiR is GPL-3.0: do not copy iNiR code).
- Ideas may be reused. Code must be written from scratch.
- matugen is GPL-2.0. Call it as an external program. Do not vendor or link it.
- niri is GPL-3.0-or-later. Build it from source as a separate program. Do not
  vendor or link it. Distribution of niri binaries follows GPL-3.0.
- Quickshell is LGPL-3.0. Use it as a runtime dependency only.
- Keep the copyright notice of any MIT code that is adapted.

## Scope and order

Work follows `docs/PLAN.md`. Stage 1 first: palette tokens, palette
generation, contrast check. No new features before stage 1 has tests.

## Code rules

- Shell scripts: `set -euo pipefail`, pass shellcheck.
- Event-driven: no polling timers except clock. Use niri `event-stream`.
- Every optional module can be disabled in config and must not load when off.
- Lite mode is the default. Effects (blur, transparency, animations) are off
  there.

## Secrets

- Never commit keys, tokens or `.env` files. `.gitignore` already blocks them.
- Never print secrets in logs, tests or chat output.

## Testing

- Palette generation: unit tests with fixed wallpapers, contrast >= 4.5:1
  for text, identical output for identical input.
- Installer: run in a VM from a clean snapshot, twice in a row (idempotent).
- Resource budget: idle RAM under 80 MB, idle CPU under 1 percent.
- Real hardware (Dell Latitude 7280) only for release builds.

## Commits

Short imperative messages in English. One logical change per commit.
