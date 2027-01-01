# Windows native build and release

**Status:** packaging and checks are implemented. Check the exact main revision and its successful CI artifacts before publishing or distributing an official release. Publish only artifacts from an exact successful protected-main Windows verification run. Manual clean desktop acceptance is required before making broad Windows 10/11 compatibility claims; when an independent Windows 10/11 desktop is unavailable, the initial release must explicitly limit its verified platform to the actual Windows Server 2025 x64 CI configuration. Never substitute the historical HTML build for a Blood binary. No release is created automatically by CI.

## Build technology

- Blood **0.0.30** x86-64 Windows (experimental 0.x), the exact compiler release.
- Clang 16+ and `lld-link.exe`, Visual Studio C++ Desktop development build tools with the Windows SDK, and PowerShell 7.
- Inno Setup **6.7.4**. It compiles the custom wizard with the approved Layer G multiresolution icon and generated graphite-themed graphics. The installer compiler is only a development dependency; end users do not install Blood, Inno Setup, Python, a browser or Node. The actual Windows candidate imports VCRUNTIME140.dll, so the latest supported Microsoft Visual C++ v14 Redistributable (x64, 2017/2019/2022-compatible runtime line) is a separate prerequisite: [official Microsoft instructions](https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist/) and [x64 runtime download](https://aka.ms/vc14/vc_redist.x64.exe). Setup checks its presence and exits with clear instructions if missing; it never downloads or installs this runtime itself. Once the prerequisite is present, the calculator and installer are offline.
- Use a native Windows x64 environment. Windows Server 2025 CI checks the PE executable, installed CLI self-test and actual native-window smoke test, but does **not** demonstrate complete desktop GUI usability on Windows 10/11.

Official Blood release notes and Windows bootstrap documentation establish that Windows archives are published, but the Windows UI stack is experimental. As of this preparation, upstream reports that the compiler/CLI build passed on 22 December 2026; it has not repeated the full desktop UI suite after rewriting the store. Treat all GUI assumptions as unverified until tested on the intended Windows machine.

## Pinned sources and integrity verification

| Component | Immutable or version-pinned source | SHA-256 |
|---|---|---|
| Blood 0.0.30 Windows x64 ZIP | [Release v0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) | `cd2afe5aeeb4a63d72cf7800b27bb349a99b069ddbae7592852778dbf9fddbec` |
| Blood release checksum manifest | Same release | `7746e7df2d132303e6f170b25d3f9be24db274abfa9dc05f87a4b2a19cd5f71f` |
| Blood's installer script | [Commit c28f090](https://github.com/anomalyco/blood/blob/c28f09053cb2fdabfd3bd6ee6aa8222ad3614309/tools/install/install.ps1) | `65312de2da87419dd4a60c38e50d41441c3e292e21a97235ced05e5b0eee9c50` |
| Inno Setup 6.7.4 compiler installer | [Release is-6_7_4](https://github.com/jrsoftware/issrc/releases/tag/is-6_7_4) | `a549929319f9120716677c685535ca4671e4b937b5fdc87e2585f32d8eb30e8c` |
| Approved Graphite Calc ICO | `assets/Graphite-Calc.ico` | `5bfa12a8ee84d42265c9742f30def37714999b12dfa75a1b89b6c076d2be4461` |

The Blood and Inno archive hashes were verified against the GitHub release asset metadata. The Blood installer script was downloaded from the pinned release commit and hashed. All downloaded build inputs are checksum-gated before execution. The upstream installer is used rather than naïvely unpacking the Blood package, because it preserves verification mtimes and std-store layout.

The package must commit a `native/package.lock` generated and reviewed using Blood 0.0.30. The build fetches those pinned dependencies and then uses frozen checks, engine-native tests and a Windows-target release build. A changed or missing lock fails CI. The build also rejects dependency URLs or commit IDs outside the reviewed Blood release; update the third-party notices and allow-list before intentionally changing dependencies.

## Local build steps (Windows x64)

Install Visual Studio Build Tools (C++ desktop workload, Windows 10/11 SDK) and official LLVM version ≥16 with `clang.exe` and `lld-link.exe`. Then in PowerShell 7 from the repository root:

```powershell
.\scripts\Install-WindowsTools.ps1 -ToolsRoot (Join-Path $env:TEMP ("graphite-tools-" + [guid]::NewGuid().ToString("N")))
# Copy the exact printed paths into these session variables:
$env:BLOOD_BIN = 'C:\path\to\graphite-tools-...\blood\bin\blood.exe'
$env:INNO_ISCC = 'C:\path\to\graphite-tools-...\inno\ISCC.exe'
$env:INNO_SETUP_ARCHIVE = 'C:\path\to\graphite-tools-...\innosetup-6.7.4.exe'
$env:INNO_ISCC_SHA256 = '<exact installed compiler hash printed by setup>'
.\scripts\Build-Windows.ps1 -AppVersion 0.1.0
.\scripts\Package-Windows.ps1 -AppVersion 0.1.0
```

The executable's imported DLLs are recorded with Microsoft's dumpbin tool; debug runtime imports fail the release build. Any native Microsoft Visual C++ runtime DLL dependency must be resolved and tested on a clean Windows desktop. An ordinary GitHub runner can hide such dependencies because it already has development tools. The executable must be a PE32+ x86-64 binary with Windows GUI subsystem (2, no console window) whose Windows resource metadata identifies `Graphite Calc` and the supplied version. Its `--self-test` must exit zero within 60 seconds and print the marker `GRAPHITE_SELF_TEST_OK`. The installer cannot be created until this test succeeds. Before candidate acceptance the installed executable must additionally emit GRAPHITE_GUI_SMOKE_OK from the native-rendering smoke path, then is launched normally, without test flags. CI requires a real foreground non-cloaked native window titled Graphite Calc, captures its actual client area, verifies nonblank rendered Carbon UI pixels, preserves the screenshot and closes the window normally. Missing graphics or interactive desktop support fails CI; it never silently bypasses native UI verification. This is a smoke test rather than a complete visual acceptance test.

The build script copies the exact approved icon into `native/assets/Graphite-Calc.ico`, so the manifest can use the Blood Windows resource specification:

```blood
windows: Windows {
    icon: "assets/Graphite-Calc.ico"
    product: "Graphite Calc"
    description: "Native offline scientific calculator"
}
```

Any additional runtime files must be explicitly listed, one package-relative regular path per line, in `native/package-files.txt`. The installer stages only the native binary, icon, explicit runtime files and mandatory verified third-party notices. Packaging fails if license text is missing or modified. A portable ZIP contains the same payload and notice files; no standalone executable is distributed without accompanying notices. Never add broad directory globs, compiler runtimes without checking redistribution terms, source files, secrets, or user data to this manifest.

## Installer behavior

- Per-user installation under `%LOCALAPPDATA%\Programs\Graphite Calc` by default. No UAC prompt, administrator access, system PATH mutation, file associations, driver, service, updater, telemetry or network download.
- Branded Welcome/Finish art, application icon, Start menu shortcut, opt-in desktop shortcut, standard modern Windows wizard with system light/dark appearance.
- Stable application ID so later versions upgrade the same installation. Uses Inno Setup's normal installed-file ownership and uninstall log. There is no recursive `[UninstallDelete]` rule. User-created files/history/preferences remain untouched.
- App data should be stored in `%LOCALAPPDATA%\Graphite Calc`, separate from binaries, and not altered by the installer or its uninstaller.

## CI and publishing gate

The workflow `Windows native verification` runs on PRs to main, main pushes and manual dispatch. It has read-only permissions and does not create tags/releases. It validates compiler checks, tests, PE metadata, the native executable's self-test, compiler/installer checksums, installed binary parity, the Start menu and selected desktop shortcut, the per-user uninstall registration, installed executable self-test, native renderer smoke marker, native keyboard calculation/copy from the actual window, isolated test-profile history, OS reduced-motion query with temporary session-only setting and restoration, process-specific outbound block, installed third-party license integrity, followed by removal of only installer-owned files. CI installs only on a disposable runner and refuses if a prior Graphite Calc installation exists. Artifacts are labeled candidates. If and only if compilation and packaging succeed but interactive verification fails, CI may upload an explicitly named UNVERIFIED-manual-test-candidate artifact with logs for testing on an actual Windows machine. It must not be published as a release or confused with a verified candidate.

Before publishing any native release:

1. Successful green CI on the exact main commit, with the actual installer EXE and SHA-256 manifest. Download the candidate and verify its hash.
2. Where an independent clean Windows 10/11 x64 desktop is reachable, install without Blood/LLVM/Inno/browser tooling dependency. If that desktop is unavailable, label the initial release with the actual Windows Server 2025 x64 tested configuration and explicitly state that independent Windows 10/11 desktop validation (including DPI, graphics, upgrade/cancel/reinstall variation) has not been performed. Do not treat a synthetic clean profile as a fresh OS installation. Launch from Start menu and confirm the real native GUI, no background browser/service. Check Display scaling at 100% / 150% / 200% where available; keyboard shortcuts, window resize, focus and inactive state. Test every calculator mode, edge cases and storage persistence against the historical v2.1 reference.
3. Verify the custom icon/banner, both Windows appearance options, installation path control, desktop shortcut opt-out, Start menu entry, optional launch, offline operation, and closing/reopening.
4. Test an upgrade from a prior candidate with history/settings, and uninstall. Confirm no user files/settings are deleted, unrelated installed programs unaffected, and no installer remnants except intentionally preserved app data. Exercise cancellation and reinstall. Verify GUI operation offline and normal-user access.
5. Sign executable and installer with a trusted Authenticode certificate if one is available. Current build is unsigned; no signing key has been supplied. Do not instruct users to disable SmartScreen or security tools. Document this status explicitly. If signing is done, rehash, verify the signature and rerun installed-binary smoke tests on the signed artifacts.
6. Create a GitHub release only from the exact green protected-main commit, with verified assets and SHA-256 hashes. Document tested Windows configuration, missing independent desktop checks, known limitations, runtime requirement and unsigned/signed status accurately. If an automated native Windows build, interaction, offline, motion or install/uninstall gate fails, publish no official release. Never silently broaden compatibility beyond the evidence.

Read [Blood Windows bootstrap](https://github.com/anomalyco/blood/blob/v0.0.30/docs/windows-bootstrap.md), [Blood package guide](https://github.com/anomalyco/blood/blob/v0.0.30/docs/guide/packages.md), [Inno Setup documentation](https://jrsoftware.org/inno-setup/documentation/), [per-user installation](https://jrsoftware.org/inno-setup/documentation/topic_setup_privilegesrequired.htm) and [uninstaller safety](https://jrsoftware.org/inno-setup/documentation/topic_uninstalldeletesection.htm). Installer created using Inno Setup by Jordan Russell and Martijn Laan.

## Verification in this environment

All nine PowerShell scripts passed syntax/AST parsing with official PowerShell 7.7.1 on Linux. The mandatory notice staging/verification helper also ran successfully on Linux with exact source notices, and failed as expected when a distributed MIT notice was modified. Workflow YAML parsed successfully; compiler and installer source digests were checked against the named official releases. Only Linux is available here, so Windows execution of the scripts, Inno compilation, native Windows compilation, GUI launch and install/uninstall require actual Windows verification. A static review does not certify a working installer. The CI workflow must be run and the logs inspected before reporting success. Installer/app-specific outbound firewall rules run only in disposable CI; active profiles must already be enabled. The test does not alter global firewall settings. The program-path rules are not a network-wide process-tree isolation sandbox. No real user profile is read for the app test.
