# Changelog

## 0.1.0 — initial native edition

First native Blood edition of Graphite Calc. It is a separate release line from the former HTML reference.

### Features

- Native Blood 0.0.30 application with nine calculator modes and offline runtime.
- Exact rational scalar arithmetic, including integer powers, factorials through 500!, and retained canonical Ans/memory. Binary64 approximation for transcendental functions, graphs and specialized calculations is documented.
- Native TeX-style expression layout, original Layer G vector branding and nine real vector-path morphing navigation icons.
- Four themes, Carbon/white initial appearance, custom accent, distinct theme wipe and accent radial splash, animated selection plates and anchored Appearance overlay; reduced-motion controls.
- Local guarded preferences, exact answer/memory and history with bookmarks; keyboard access and Windows clipboard integration.
- Custom branded per-user Windows installer, optional desktop shortcut, Start menu entry, and user-data-preserving uninstaller.
- Pinned toolchain, independent native core verification, Windows native build, actual window/key/clipboard/offline and installer verification gates.

### Compatibility and known boundaries

- Windows x86-64 is the intended target; the Microsoft Visual C++ v14 x64 Redistributable is required. The installer does not download or install system runtimes automatically.
- Binary64 graph sampling and specialized functions have finite numerical precision. Native typesetting uses restricted TeX conversion and system-font fallback metrics, not browser KaTeX or arbitrary external TeX macros.
- No Authenticode certificate has been supplied; any published installer will state its actual signing status.
- Actual Windows Server 2025 x64 automation verified the native application, installation, normal GUI interaction, copy/history, offline clean-profile operation, system reduced-motion setting and uninstall. Independent clean Windows 10/11 desktop OS validation is not claimed. Publication is gated on exact protected-main verification and matching artifact checksums.
