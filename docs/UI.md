# Native Graphite Calc UI

The native package uses Blood 0.0.30's `ui`, `ui.app`, `motion`, and `math.tex` modules. It does not embed a browser, HTML, JavaScript, or a webview. The calculation screens and event/state handling are Blood. `platform.c` is a small Windows interoperability shim for reading the OS animation preference and copying the explicitly requested result to the OS clipboard. It does not implement the calculator or render the interface.

## Native interaction

- Standard and Scientific: editable expression, native rendered typeset mathematical display, keypad, secondary scientific functions, keyboard entry, degree/radian toggle, result, 8/10/12/15-digit preference, undo/redo, memory, bookmarks/history, clipboard copy. Exact retained Ans is independent of the displayed rounded result.
- Programmer: 8/16/32/64-bit fixed-width arithmetic and bases 2/8/10/16, typed operands, operator controls. Equation solver, matrices, statistics, unit/currency and date math expose labeled fields and Calculate actions. Manual currency rates only.
- Graphing: two native canvas curves, discontinuity guard, graph pan/zoom/reset, calculator Ans context and point evaluation. Graphing uses binary64, not exact rational arithmetic. Optional graph preview is off on fresh launch; enable in Appearance.
- Carbon, Graphite, Paper and Linen themes; fresh Carbon and white default accent. Custom hexadecimal RGB accent with relative-luminance contrast. The Layer G mark is triangulated from the original approved vector; Windows package metadata embeds the original multi-size ICO.
- The theme change displays an old-background-colored spatial wipe, revealing the new palette. Accent changes display a distinct expanding circular splash with decreasing opacity. Both use the native spring scheduler, skip initiating motion when the app toggle or Windows system reduced-motion setting disables animations, and snap under the Blood scene's Reduced/Instant preference. The app-level motion toggle is persistent.
- Per-user preferences, exact answer, memory and history use the versioned/guarded native storage module; atomic write and malformed state recovery are implemented. No network calls are required for runtime.
- On narrower windows, navigation uses compact mode choices, scrollable content, and history switches to an in-workspace view rather than disappearing. Buttons/fields and graph labels use native accessibility metadata.

## Native test entry points

* `Graphite-Calc.exe --self-test`: checks representative math and all nine tool families; prints `GRAPHITE_SELF_TEST_OK` only on success.
* `Graphite-Calc.exe --gui-smoke-test`: opens the actual native Blood window, draws the real calculator UI, requires valid nonempty pixel readback, then submits the same scene onscreen. Prints `GRAPHITE_GUI_SMOKE_OK` only after the window/render/present checks succeed. It does not substitute a web or headless-only app for normal launch.
* `blood test --engine native`: calculation, storage, math rendering, and UI declaration/regression tests (native FakeShell for deterministic layout and animation geometry, in addition to real GUI smoke).

## Differences and verification boundaries

Native graphs sample binary64 and can omit clipping/asymptotic segments; numerical proofs should use the calculation tools. The native UI renders mathematical expressions via restricted TeX conversion and positioned glyph/rule layout; it is not KaTeX, and arbitrary external TeX macros are not interpreted. Native default font metrics and glyph fallback do not promise pixel equality with browser KaTeX. The tool forms may differ from the browser keypad/widgets. Native Windows rendering, installer installation/uninstallation, and OS clipboard behavior are platform gates, not assumed from a Linux compiler check.
