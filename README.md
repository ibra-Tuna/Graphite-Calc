<p align="center">
  <img src="assets/Graphite-Calc-banner.svg" alt="Graphite Calc — Layer G" width="850">
</p>

# Graphite Calc

A native, offline Windows scientific calculator built with [Blood](https://blood-lang.org/). Graphite Calc brings a monochrome, precision-focused interface to everyday calculations, graphing and scientific work.

**Status: native implementation in development.** No Windows release or installer is published until the native build and verification gates pass. This repository is not an HTML calculator or a webview wrapper.

## Design and intended feature set

- Nine modes: Standard, Scientific, Programmer, Graphing, Equation solver, Matrices, Statistics, Unit converter and Date math.
- Carbon dark theme with white default accent, four selectable themes, custom accent, theme wipe animation, distinct accent splash animation, and an optional function preview.
- Native vector controls, keyboard-first input, readable mathematical notation, responsive window layout, local history, memory and saved calculations.
- Offline calculations. Currency rates, if supported, are supplied manually.

The previously verified Graphite Calc 2.1 reference defines the visual and behavioral target; native parity is evaluated separately. See [parity and release criteria](docs/parity.md). The Blood toolchain and native Windows support are experimental; build and runtime verification is mandatory.

## Build from source

The pinned compiler is Blood **0.0.30**. Windows x86-64 requires its documented Windows prerequisites: LLVM/Clang, lld-link, Visual Studio C++ Build Tools and the Windows SDK.

Follow the official [Windows bootstrap guide](https://github.com/anomalyco/blood/blob/v0.0.30/docs/windows-bootstrap.md). The native build scripts, tests, and installer instructions will be included with the implementation; for now, this branch is the project foundation.

## Project layout

- `assets/` — approved Layer G identity, logos, vector banner, Windows icon source and font license.
- `native/` — Blood source and tests (under development).
- `installer/` and `scripts/` — native installer and reproducible build tooling (under development).
- `docs/` — release criteria, documented limitations and development guidance.

## Releases

Only verified Windows-native executables and installers will be published under [Releases](https://github.com/ibra-Tuna/Graphite-Calc/releases). The installer will include the application icon, shortcuts and an uninstall path. No installer is currently available. Do not download unofficial binaries.

## Security and contributions

Read [SECURITY.md](SECURITY.md) and [CONTRIBUTING.md](CONTRIBUTING.md). All releases are gated by native Windows build and verification evidence. The project does not send calculations or history to a service.

The repository's project license has not yet been selected. The included Inter assets retain their [SIL Open Font License](assets/Inter-LICENSE.txt); a public repository does not itself grant a license for other project files.
