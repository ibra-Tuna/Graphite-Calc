# Native verification status

Graphite Calc is a genuine Blood application with native Windows rendering, not an HTML calculator or WebView wrapper. The initial native edition uses Blood 0.0.30 and a locked first-party dependency graph.

## Automated tests

- **46/46** full native tests passed on Linux x86-64 with Clang 19.1.7. Compiler checking passed. The native Linux design executable was built and self-tested.
- The independent Linux CI lane passed **21/21** native core, **21/21** Blood VM core, **6/6** native persistence tests and deterministic native icon generation.
- Exact arithmetic, integer powers and factorials use rational arithmetic; transcendental functions, graph sampling and specialized solvers use binary64. See [ENGINE.md](ENGINE.md) for numerical contracts and limitations.
- Native TeX-style display passed actual layout/paint tests; arbitrary external TeX macros and browser KaTeX pixel parity are not claimed. See [MATH_DISPLAY.md](MATH_DISPLAY.md).
- Native UI tests cover nine modes, Carbon/white defaults, all four themes, exact original vector icon morph geometry, distinct theme wipe and accent radial splash, anchored Appearance popup and morphing selection plate geometry, reduced motion, guarded local storage, out-of-range exact Ans recovery, and focused/unfocused actual Windows host-wire keyboard routing. See [UI.md](UI.md) and [ICONS.md](ICONS.md).

## Actual Windows verification

The protected PR's [Windows CI run 53174947548](https://github.com/ibra-Tuna/Graphite-Calc/actions/runs/53174947548) passed every gate on **Windows Server 2025 x64**:

- **46/46** native tests; compiled native x86-64 PE32+ Windows GUI subsystem 2 (no console window) and verified product/version metadata.
- Actual executable `--self-test`, native GUI pixel/presentation smoke, and normal native window boot and foreground rendering.
- Real keyboard input `2+3`, Enter, native Ctrl+C; test clipboard equaled 5 and a fresh isolated user profile's history recorded `2+3=5`.
- Windows client-area animation preference set to full and instant for testing, app reported the corresponding native motion status, and original runner preference restored.
- Preserved all mandatory third-party notices, verified installer/executable hashes and exact installed payload.
- Compiled the custom branded Inno Setup 6.7.4 installer; installed it per user, verified Start menu/desktop shortcuts and uninstall registration, then uninstalled normally.
- Per-executable outbound firewall blocks applied during setup and app tests; actual app ran and shut down normally with no runtime network dependency in that test.
- Uninstall preserved unrelated user-created file and isolated history.

This test was conducted in a disposable runner, including a fresh synthetic LOCALAPPDATA profile. It was **not** an independent clean Windows 10/11 desktop OS installation. No separate Windows desktop computer was available for manual acceptance. Windows 10/11 hardware, DPI/graphics variations, upgrade/cancel/reinstall flows and runtime availability on a clean desktop remain unverified unless subsequently documented.

The import audit identified `VCRUNTIME140.dll`, and the installer checks the Microsoft Visual C++ x64 runtime prerequisite rather than downloading or installing it automatically. This edition is unsigned; no signing certificate was supplied.

## Publication

The native release must correspond to a successful exact protected-main Windows CI commit and validated SHA-256 artifacts. [Windows packaging and release scope](WINDOWS_PACKAGING.md) specifies the tested platform and runtime limits. The project does not claim a Windows 10/11 desktop validation it has not performed.
