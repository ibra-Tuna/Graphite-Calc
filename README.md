<p align="center">
  <img src="assets/Graphite-Calc-banner.svg" alt="Graphite Calc — Layer G" width="850">
</p>

# Graphite Calc

A native, offline Windows scientific calculator built with [Blood](https://blood-lang.org/), with a monochrome, precision-focused interface.

**Status: native implementation in verification.** This is the genuine Blood implementation, not an HTML calculator or a webview wrapper. Native Windows artifacts are not published until the build, installer and actual desktop acceptance gates pass. See [native port status](docs/NATIVE_STATUS.md).

## Design and intended feature set

- Nine modes: Standard, Scientific, Programmer, Graphing, Equation solver, Matrices, Statistics, Unit converter and Date math.
- Carbon dark theme, white default accent, four themes, custom accents, optional function preview, distinct theme wipe and accent splash transitions.
- Native vector controls, keyboard input, native TeX-style mathematical notation, true vector path morphs, anchored Appearance popup and morphing selection plates, responsive window layout, and local history, memory and saved calculations.
- Offline computations; manual currency rates.

The Graphite Calc 2.1 reference defines the design and interaction target; this port is independently tested. Precision and supported behavior can differ from the reference. Read the [engine contract](docs/ENGINE.md), [native UI](docs/UI.md), and [parity and release criteria](docs/parity.md).

## Build and verify

Pin Blood **0.0.30**, LLVM/Clang 16+, MSVC C++ Desktop Build Tools and Windows SDK. Follow [Windows packaging instructions](docs/WINDOWS_PACKAGING.md) entirely before building.

From the repository root in PowerShell 7 on Windows x64:

```powershell
.\scripts\Install-WindowsTools.ps1
# Set BLOOD_BIN and INNO_ISCC to the printed verified paths when running locally.
.\scripts\Build-Windows.ps1 -AppVersion 0.1.0
.\scripts\Package-Windows.ps1 -AppVersion 0.1.0
```

The Windows workflow performs native compiler checks, tests, PE validation, actual executable and GUI smoke, builds the custom installer, and verifies install/uninstall safety. Linux core CI runs the exact same engine and persistence source separately from native UI dependencies.

## Project layout

- `native/` — Blood application, calculation engine, persistence and tests; exact dependencies in package.lock.
- `assets/` — approved Layer G logos, banners, app icon and Windows ICO.
- `installer/` and `scripts/` — custom installer and pinned build/test scripts.
- `tests/` — isolated native core/storage test manifests.
- `docs/` — engine contracts, storage, verification and release guidance.

## Releases

Only verified Windows-native executables and installers will be published under [Releases](https://github.com/ibra-Tuna/Graphite-Calc/releases). The installer will run per user, include the approved icon and shortcuts, and leave user settings intact on uninstall. There is no official release at present.

## Security and contributions

Read [SECURITY.md](SECURITY.md) and [CONTRIBUTING.md](CONTRIBUTING.md). The calculator uses local state and does not send expressions or history to a service.

The project's license has not yet been selected. Inter assets retain their [SIL Open Font License](assets/Inter-LICENSE.txt); Blood and other dependencies retain their upstream licenses. A public repository does not itself grant a license for other project files.
