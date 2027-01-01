# Native port status

The source on this branch is under verification, not a finished Windows release. The project uses actual Blood source code and native UI components; no browser or WebView is part of the native implementation.

## Verified development results

- Blood 0.0.30 and 13 pinned first-party package dependencies, including exact rational arithmetic and native TeX typesetting. Complete integrated source passed compiler checking on Linux.
- Engine: **21/21** actual Linux native tests and **21/21** Blood VM tests; independent GitHub Linux CI confirmed both. Exact arithmetic, integer powers and factorials use rational arithmetic. Transcendental functions, graph sampling and specialized solvers use binary64; see [ENGINE.md](ENGINE.md) for actual limitations.
- Storage: the initial **5/5** native Linux tests include safe temporary filesystem persistence, guarded malformed data recovery, exact Ans/memory, bounded state and atomic writes. On initial Windows CI, two storage tests detected use of POSIX-only path helpers. The implementation now uses explicit host path flavors and rejects non-fully-qualified Windows user data locations. The corrected storage module passes **6/6** native Linux tests, including the new cross-platform path regression. Windows re-verification is required. See [STORAGE.md](STORAGE.md).
- Native math display: **4/4** actual Linux native tests passed, exercising restricted infix-to-TeX transformation, real layout, and native glyph/rule painting. Default system-font fallback metrics are not a claim of complete KaTeX visual parity. See [MATH_DISPLAY.md](MATH_DISPLAY.md).
- Native nine-mode UI includes approved Layer G vector mark, Carbon default, theme wipe, accent radial splash, optional graph preview, graph pan/zoom and Ans, keyboard input, native history/preferences, Windows clipboard and system animation preference. Distinct motion and reduced-motion tests are part of the native suite.
- Initial Windows verification installed the checksum-pinned compiler and installer tools, passed native compiler check, and ran **28/30** native tests successfully. The two storage failures prevented the build and installer release. Source fixes above must pass a fresh Windows run.

## Remaining release gates

- Complete native integrated runtime tests and actual Windows PE executable build.
- Native window render, graphical usability and Windows system-motion behavior; clean desktop test on Windows 10/11 x64.
- Branded custom installer compilation, correct install/uninstall and unrelated-user-data preservation.
- Verify imported runtime DLLs, clean-machine execution, signing status, and release SHA-256.
- No official installer or portable release is published until all gates pass.

CI is a candidate verification mechanism, not automatic release publication.
