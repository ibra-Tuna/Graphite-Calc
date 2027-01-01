# Native port status

The source on this branch is under verification, not a finished Windows release. The project uses actual Blood source code and native UI components; no browser or WebView is part of the native implementation.

## Verified development results

- Blood 0.0.30 and 13 pinned first-party package dependencies, including exact rational arithmetic and native TeX typesetting. Complete integrated source passed compiler checking and **44/44** native Linux tests after the final correctness regression.
- Engine: **21/21** actual Linux native tests and **21/21** Blood VM tests; independent GitHub Linux CI confirmed both. Exact arithmetic, integer powers and factorials use rational arithmetic. Transcendental functions, graph sampling and specialized solvers use binary64; see [ENGINE.md](ENGINE.md) for actual limitations.
- Storage: the initial **5/5** native Linux tests include safe temporary filesystem persistence, guarded malformed data recovery, exact Ans/memory, bounded state and atomic writes. On initial Windows CI, two storage tests detected use of POSIX-only path helpers. The implementation now uses explicit host path flavors and rejects non-fully-qualified Windows user data locations. The corrected storage module passes **6/6** native Linux tests, including the new cross-platform path regression. Windows re-verification is required. See [STORAGE.md](STORAGE.md).
- Native math display: **4/4** actual Linux native tests passed, exercising restricted infix-to-TeX transformation, real layout, and native glyph/rule painting. Default system-font fallback metrics are not a claim of complete KaTeX visual parity. See [MATH_DISPLAY.md](MATH_DISPLAY.md).
- Native nine-mode UI includes approved Layer G vector mark, Carbon default, theme wipe, accent radial splash, optional graph preview, graph pan/zoom and Ans, keyboard input, native history/preferences, Windows clipboard and system animation preference. The completed design snapshot also includes genuine vector-path icon morphing (77 paired segments), anchored Appearance popup geometry, morphing selection plates, and headless tests for full vs instant motion and OS override. See [UI.md](UI.md) and [ICONS.md](ICONS.md). Distinct motion and reduced-motion tests passed in the 43/43 design suite. The final 44th regression prevents an exact out-of-binary64-range Ans (such as 500!) from becoming a false zero graph approximation after loading stored state; unreadable Windows motion preference now fails safe to instant.
- Initial Windows verification installed the checksum-pinned compiler and installer tools, passed native compiler check, and ran **28/30** native tests successfully. The two storage failures prevented the build and installer release. After the fix, the second Windows run passed all **36/36** native tests, built the real x64 PE, verified its metadata, and executed the native self-test with the success marker. Installer compilation was blocked by Inno’s executable version resource placeholder; a checksum + actual compiler engine version probe replaced that invalid assumption and passed on the third verified Windows run. The next compiler failure was a Pascal comment in the [Code] section, now corrected. The corrected design source then passed all **43/43** Windows native tests and built a real PE whose self-test succeeded. The next Inno failure was a nested-brace Pascal comment in the prerequisite preflight, now removed. A further Windows run is required for the installer and actual interactive desktop gate. Runtime import audit identified VCRUNTIME140.dll, so clean-machine Microsoft runtime availability must be checked.

## Remaining release gates

- Re-verify the exact final native source after UI polish and installer version-check correction.
- Native window render, graphical usability and Windows system-motion behavior; clean desktop test on Windows 10/11 x64.
- Branded custom installer compilation, correct install/uninstall and unrelated-user-data preservation.
- Verify imported runtime DLLs, clean-machine execution, signing status, and release SHA-256.
- No official installer or portable release is published until all gates pass.

CI is a candidate verification mechanism, not automatic release publication.
