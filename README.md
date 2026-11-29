<h1 align="center">Mem Redux</h1>

<p align="center">
	<a href="https://github.com/Miku0139oao/memredux/releases"><img src="https://img.shields.io/github/v/release/Miku0139oao/memredux?style=flat-square&include_prereleases&label=version" /></a>
	<a href="https://github.com/Miku0139oao/memredux/releases"><img src="https://img.shields.io/github/downloads/Miku0139oao/memredux/total.svg?style=flat-square" /></a>
	<a href="https://github.com/Miku0139oao/memredux/issues"><img src="https://img.shields.io/github/issues-raw/Miku0139oao/memredux.svg?style=flat-square&label=issues" /></a>
	<a href="https://github.com/Miku0139oao/memredux/graphs/contributors"><img src="https://img.shields.io/github/contributors/Miku0139oao/memredux?style=flat-square" /></a>
	<a href="https://github.com/Miku0139oao/memredux/blob/master/LICENSE"><img src="https://img.shields.io/github/license/Miku0139oao/memredux?style=flat-square" /></a>
</p>

> [!WARNING]
> **Mem Redux is an unofficial community continuation (fork) of [Mem Reduct](https://github.com/henrypp/memreduct) by Henry++.** It is not affiliated with, endorsed by, or sponsored by the upstream project or its author.
>
> The **only official download location** is this repository's [Releases](https://github.com/Miku0139oao/memredux/releases) page. Fake "Mem Reduct" websites and trojanized installers have been reported in the wild (see upstream issues [#301](https://github.com/henrypp/memreduct/issues/301) and [#323](https://github.com/henrypp/memreduct/issues/323)) — treat every other source as untrusted.

-------

<p align="center">
	<img src="/images/memreduct.png?cachefix" />
</p>

### Description:
Lightweight real-time memory management application to monitor
and clean system memory on your computer.

The program used undocumented internal system features (Native API) to clear system cache (system working set, working set, standby page lists, modified page lists) with variable result ~10-50%. Application it is compatible with <s>Windows XP SP3</s> Windows 7 SP1 and higher operating systems.

You can download either the installer or portable version. For correct working you are require administrator rights.

```
To activate portable mode, create "memredux.ini" in application folder, or move it from "%APPDATA%\Mem Redux".
```

### System requirements:
- Windows 7, 8, 8.1, 10, 11 (64-bit/ARM64)
- An SSE2-capable CPU
- <s>KB2533623</s> [KB3063858](https://www.microsoft.com/en-us/download/details.aspx?id=47442) update for Windows 7 was required

### Project status:
Mem Redux continues development from upstream `master` (v3.5.2 plus ~40 unreleased fixes). The first branded release, **v1.0.0**, is in progress — see [ROADMAP.md](/ROADMAP.md) for scope and acceptance criteria.

### Verification:
Every release ships `SHA256SUMS` plus GPG signatures (`.asc`) for each artifact, produced with the project's own key — upstream signing keys are **not** used for Mem Redux binaries.

```
key fingerprint: 357AE4E082244B00A84E2E8449CBB9A4E6CB6F71
public key:      pubkey.asc
```

```sh
gpg --import pubkey.asc
gpg --verify SHA256SUMS.asc SHA256SUMS
sha256sum -c SHA256SUMS
```

On Windows: `Get-FileHash <file> -Algorithm SHA256` and compare against `SHA256SUMS`.

---
### Upstream project & credit
- Mem Reduct by Henry++: https://github.com/henrypp/memreduct
- This fork keeps the full upstream history and GPLv3 licensing; see [NOTICE](/NOTICE).
---
(c) 2011-2026 Henry++ and Mem Redux contributors
