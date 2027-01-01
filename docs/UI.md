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

## Native interaction polish

The desktop mode rail now uses the original paired SVG path geometry for all nine mode icons, converted to matching line/quadratic/cubic segments and interpolated point-by-point with Blood's native spring scheduler. This is an actual shape morph, not a rotating or translating bitmap. The icon helper is tested at start, intermediate and end progress and through the native canvas stroke writer.

Appearance uses a modal panel whose anchor is derived from the same rail/toolbar layout as its trigger. On desktop, the panel opens immediately to the right and aligns with the Appearance action's bottom edge; at compact width, the panel opens below the rightmost Style action and aligns to that action's right edge. Its height springs from the corresponding edge. The backdrop and Escape dismiss the panel. The native geometry test compares the actual layout rectangles of each trigger and panel. This is intentionally a specific deterministic anchor layout, not a claim that pinned Blood exposes a general arbitrary DOM-like popover anchor API.

Theme and precision choice rows retain fixed label/hit-target positions while a separate shared plate moves, changes width through the intermediate fractional progress and changes its corner radius. Reduced or disabled motion snaps the plate, icons and menu geometry. The OS preference is sampled before the initial draw and again on UI messages. `--motion-status` exposes the same `SystemParametersInfoW(SPI_GETCLIENTAREAANIMATION)` result as `GRAPHITE_MOTION=instant` or `GRAPHITE_MOTION=full` for disposable CI verification. The user's Windows settings are not modified by the application.

### Persistence and motion hardening

When a retained rational Ans or memory value is restored, the canonical exact value determines its binary64 representation. If the rational cannot be represented (for example 500!), native approximation is marked unavailable rather than interpreting a stored fallback zero as the true value. Scalar exact continuation remains valid; graphing an out-of-range Ans reports an error. Regression-tested through the native storage codec and graph evaluation. If the Windows animation-preference query fails, motion now fails safe to instant rather than assuming full-motion consent.

### Windows keyboard and GUI executable hardening

Blood 0.0.30 maps the physical Windows/Linux Ctrl key to its portable `Cmd` modifier and maps the physical Windows/Super key to `Ctrl`. The application binds Copy, Undo and Redo to the portable primary modifier (including Shift+Z for redo), not the OS key. Shifted punctuation is delivered as the already-shifted scalar plus Shift, so both shifted and unshifted operator bindings are present. Two native regression tests replay actual Windows host wire key/text codes through a real Blood Scene with the expression focused and unfocused; both must evaluate 2+3 and route result Copy as 5. The OS clipboard integration verifies the owning window is part of this application and briefly retries if another process is momentarily reading the clipboard. Actual Windows clipboard behavior remains an installed-application CI gate.

The Windows package uses Blood's documented `-Wl,/SUBSYSTEM:WINDOWS` flag, letting the pinned compiler inject its correct `mainCRTStartup` entry automatically. The Windows release gates validate a GUI PE and explicitly redirected command-line smoke output. No Linux subsystem or calculation behavior changes.
