# Mem Redux — Roadmap

Mem Redux is an unofficial community continuation of [Mem Reduct](https://github.com/henrypp/memreduct) by Henry++ (GPLv3).
The decisions below were made for the v1.0.0 cycle and guide day-to-day work.

## Ground rules

- **Pull-only upstream relationship.** The `upstream` remote is read-only: bug fixes and locale updates may be cherry-picked manually and reviewed monthly. No pull requests are sent upstream.
- **License: GPLv3.** Every release ships a corresponding source archive; all modifications are noted in the changelog. Upstream copyright notices are preserved; see `NOTICE`.
- **No impersonation.** The fork uses its own name, icon, signing key and installer identity. It coexists with upstream builds (separate install dir, uninstall key, settings path, scheduled task and mutex).
- **Targets.** Windows 7 SP1+ (x64 / ARM64). 32-bit is dropped. Toolchain: MSVC v143 (VS2022), pinned Windows SDK 10.0.26100.0.
- **Reproducible builds.** A clean `git clone --recursive` plus the release workflow must produce all artifacts. The shared Henry++ `routine` library is vendored as a pinned submodule of its own fork with minimal URL patches; `builder` is not used (unlicensed).

## Versioning & signing

- First release: **v1.0.0** ("forked from Mem Reduct v3.5.2 + unreleased master fixes").
- Releases are signed with the project GPG key (fingerprint in release notes) plus `SHA256SUMS`. No Authenticode certificate for now.

## M1 — v1.0.0 "revival" (in progress)

| WP | Scope | Status |
|---|---|---|
| WP0 | Fork & identity: repo, README/NOTICE, roadmap | done |
| WP1 | Reproducible build: routine fork + submodule, v143 retarget, own locale generator, packaging. NSIS installer (superseded the Inno plan: Inno bundles its own uninstaller identity we cannot rebrand cleanly) | done |
| WP2 | CI & release: GitHub Actions (x64/ARM64), smoke checks, locale drift check, GPG + SHA256, tag-driven release | done |
| WP3 | Brand: APP_* metadata, `memredux.exe`, new icon, settings migration, own uninstall/Run/task/mutex identities, updater points to fork manifest | done |
| WP4 | High-impact fixes: #312 (UI hang during clean), #249 (blank main window), #262/#281 (pagefile percentage display), #229 (tray digit aliasing) | done (code level; see acceptance notes) |
| WP5 | Port of stuck upstream PR #271 (32-bit alpha tray icon, with its three known defects fixed) and #269 (one-line guard); credit XakerTwo; #270 is obsolete | done |
| WP6 | Quick wins: #294 Spanish locale keys, locale drift green; verify/document #191/#288 autosave-cooldown behavior | done |
| WP7 | Release v1.0.0: signed artifacts, source archive, release notes, acceptance run | in progress |

**M1 acceptance**

- Clean clone + one CI workflow produce `setup.exe`, portable archives, complete source archive and SHA256 for x64 and ARM64 — no out-of-tree/sibling repositories required. **Verified:** release dry-run 46251851650 (and every `build.yml` run since) builds both architectures and packages/signs all assets.
- All artifacts verify against the new project GPG key; `SHA256SUMS` published. **Verified:** dry-run bundle — all five `.asc` detached signatures report "Good signature" against the committed `pubkey.asc`; PE machines 0x8664 / 0xAA64.
- Update checker reads only the fork manifest; a build pointed at the upstream manifest must not download or install upstream binaries. **Verified by source review:** `VERSION` keys on `memredux` and points to fork release URLs; `language=0` so the language component can never trigger (the fork `.lng` has no `[Russian] 000` version key).
- #312: 10 consecutive cleans without a >2 s "Not Responding" freeze (full async cleaning lands in M2). **Implemented:** cleaning runs on a worker thread and posts its result back; the dialog message loop no longer blocks. Live 10-clean freeze measurement could not be run in this environment (requires an elevated session; the UAC prompt was declined) — still to be confirmed manually before/after release.
- #249: no blank main window on previously affected Windows 11 machines. **Verified:** with the `.lng` removed, the UI falls back to embedded English strings instead of rendering an empty window; locale string lookup falls back to resources when the locale table is NULL.
- #229: before/after screenshots show no aliasing. **Verified:** pixel dump of the generated 32-bpp tray bitmap shows per-pixel alpha with antialiased font edges and fully transparent rounded corners.
- Spanish locale complete; locale drift check green. **Verified:** Spanish UI and About dialog fully translated in a live run; `tools/build_locale.py --check` green in CI.
- Coexistence with upstream Mem Reduct verified (install, uninstall, autostart). **Partially verified:** first start imports the upstream profile (`%APPDATA%\Henry++\Mem Reduct\memreduct.ini`) into `%APPDATA%\Mem Redux\memredux.ini` (marker key confirmed). Installer install/uninstall/autostart coexistence still needs an elevated run.

## M2 — quality & modernization

Async cleaning with progress/cancel; modularize `src/main.c` (~2.6k lines); CI tests + static analysis; sleep-aware schedules (#325); silent `-clean` (#280); hide tray icon (#302); "clean when above" improvements (#288); CONTRIBUTING/SECURITY; translation-workflow automation.

## M3 — differentiation

Exclusions list (#289, #208); committed/standby-memory triggers (#285, #265, #176); service mode (#169); own winget package; Authenticode evaluation.

## Issue triage notes

- Demand signals on upstream issues are unreliable (e.g. #178's reactions are laughs; #221 is negative attention). Validate needs before building.
- Upstream merges locales almost exclusively; code PRs are largely rejected — do not plan around upstream acceptance.

## Building

Prerequisites: Visual Studio 2022 (MSVC v143, Windows SDK 10.0.26100.0), NSIS 3.x, Python 3 and GPG only for packaging/signing.

```sh
git clone --recursive https://github.com/Miku0139oao/memredux.git
msbuild memreduct.sln -property:Configuration=Release -property:Platform=x64      # or ARM64
python tools/build_locale.py                         # regenerate bin/memredux.lng from bin/i18n/*.ini
makensis /DAPP_VERSION=1.0.0 packaging/memredux.nsi  # installer -> dist/
pwsh tools/package.ps1 -Version 1.0.0                # portable + source archives -> dist/
```

`bin/memredux.lng` is generated from `bin/i18n/*.ini`; edit the `.ini` files, never the `.lng`. The release workflow (`.github/workflows/release.yml`) runs all of the above on every `v*` tag, signs every artifact (GPG detached, armored), refuses to publish unsigned, and publishes the GitHub release; `build.yml` builds and smoke-checks every push.
