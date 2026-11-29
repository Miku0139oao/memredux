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

| WP | Scope |
|---|---|
| WP0 | Fork & identity: repo, README/NOTICE, roadmap |
| WP1 | Reproducible build: routine fork + submodule, v143 retarget, own locale generator, Inno/portable packaging |
| WP2 | CI & release: GitHub Actions (x64/ARM64), smoke checks, locale drift check, GPG + SHA256, tag-driven release |
| WP3 | Brand: APP_* metadata, `memredux.exe`, new icon, settings migration, own uninstall/Run/task/mutex identities, updater points to fork manifest |
| WP4 | High-impact fixes: #312 (UI hang during clean), #249 (blank main window), #281 (commit/virtual memory display), #229 (tray digit aliasing) |
| WP5 | Port of stuck upstream PR #271 (32-bit alpha tray icon, with its three known defects fixed) and #269 (one-line guard); credit @XakerTwo; #270 is obsolete |
| WP6 | Quick wins: #294 Spanish locale keys, locale drift green; verify/document #191/#288 autosave-cooldown behavior |
| WP7 | Release v1.0.0: signed artifacts, source archive, release notes, acceptance run |

**M1 acceptance**

- Clean clone + one CI workflow produce `setup.exe`, portable archive, PDBs and SHA256 for x64 and ARM64 — no out-of-tree/sibling repositories required.
- All artifacts verify against the new project GPG key; `SHA256SUMS` published.
- Update checker reads only the fork manifest; a build pointed at the upstream manifest must not download or install upstream binaries.
- #312: 10 consecutive cleans without a >2 s "Not Responding" freeze (full async cleaning lands in M2).
- #249: no blank main window on previously affected Windows 11 machines.
- #229: before/after screenshots show no aliasing.
- Spanish locale complete; locale drift check green.
- Coexistence with upstream Mem Reduct verified (install, uninstall, autostart).

## M2 — quality & modernization

Async cleaning with progress/cancel; modularize `src/main.c` (~2.6k lines); CI tests + static analysis; sleep-aware schedules (#325); silent `-clean` (#280); hide tray icon (#302); "clean when above" improvements (#288); CONTRIBUTING/SECURITY; translation-workflow automation.

## M3 — differentiation

Exclusions list (#289, #208); committed/standby-memory triggers (#285, #265, #176); service mode (#169); own winget package; Authenticode evaluation.

## Issue triage notes

- Demand signals on upstream issues are unreliable (e.g. #178's reactions are laughs; #221 is negative attention). Validate needs before building.
- Upstream merges locales almost exclusively; code PRs are largely rejected — do not plan around upstream acceptance.

## Building

To be documented once WP1/WP2 land (planned: `git clone --recursive` + MSBuild/CI).
