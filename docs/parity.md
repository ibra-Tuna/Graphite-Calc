# Native version parity and release gates

Graphite Calc 2.1 is the reference target. The native Blood port must establish its own test results; the HTML edition's 45 calculation tests and three Chromium suites do not verify a native executable.

## Required functionality

| Mode | Acceptance criteria |
|---|---|
| Standard | Arithmetic precedence, percentage behavior, memory, history, copy, undo/redo. |
| Scientific | Decimal arithmetic, real functions, angle modes, exact quadrants, domain/range checks, LaTeX-style mathematical display and typed input. |
| Programmer | Unsigned 8/16/32/64-bit operations, shifts, rotation, base conversion, bit selection. |
| Graphing | Function input, multiple curves, toggle and delete, pan/zoom, discontinuities, coordinate inspection. |
| Equation solver | Linear, quadratic, repeated and complex roots; stable handling of large coefficients. |
| Matrices | 2×2 and 3×3 addition, subtraction, multiplication, determinant, inverse, transpose. |
| Statistics | Population/sample variance, mean, median, sum, range, standard deviation, histogram. |
| Unit converter | Physical units and manual currency rate; reject rates ≤ 0 and below-absolute-zero temperatures. |
| Date math | Calendar day difference, week/month/year offset, leap-day and month-end clamping. |

## Core regression examples

- 0.1 + 0.2 = 0.3, 2 + 3 × 4 = 14, 2^3^2 = 512, −2^2 = −4.
- Standard 200 + 10% = 220; sin(30°) = 0.5; tan(90°) undefined.
- sin(360000000000000°) = 0; tangent after many full rotations is undefined at an odd right angle.
- round(−1.5) = −2 in calculator and graph; 500! results remain reusable in subsequent calculations, if declared numerical range supports it.
- Unsigned 8-bit 255 + 1 = 0; shift beyond word width rejected.
- Quadratic x² − 5x + 6 = 0 → 2 and 3; x² + 1 = 0 → ±i.
- Matrix [[1,2],[3,4]] determinant −2; singular inverse rejected.
- Sample standard deviation of 1,2,3 = 1; population variance of 1,2,3,4 = 1.25.
- 360 km/h = 100 m/s; 32°F = 0°C; invalid currency rate rejected.
- 2024-01-31 + 1 month = 2024-02-29; 2024-02-29 + 1 year = 2025-02-28.

## Native numeric caveat

The reference uses Decimal.js at 36 significant digits and exponent range ±5000. Blood 0.0.30 ships a fixed 96-bit decimal representation and arbitrary-precision rational arithmetic. Floating-point transcendentals may have different precision from the reference. Native implementation must document its actual precision, supported domains and range and cannot claim exact parity without matching tests.

## Release checklist (fail closed)

1. Pinned Windows x86-64 Blood compiler and dependencies verified by SHA-256; package lock committed.
2. Native tests pass for all claimed features. Native math display and UI verified, keyboard and accessibility evaluated. Theme changes use a wipe; accent changes use a distinct splash. Both respect reduced-motion and animation settings.
3. Windows CI builds the actual EXE and exercises native window startup/render and a controlled exit; run on a real target Windows machine for smoke checks if CI lacks usable graphics.
4. Installer installs and uninstalls cleanly in an isolated target directory, shows matching version/icon, creates expected shortcut, never removes unrelated user files.
5. App runs offline after install, no downloaded scripts or runtime network dependency.
6. Release notes distinguish actual native precision and limitations; EXE/installer SHA-256 sums attached. No unsigned executable is claimed signed.
7. Only publish an official release after all applicable checks pass.

Blood references: [v0.0.30 release](https://github.com/anomalyco/blood/releases/tag/v0.0.30), [Windows bootstrap](https://github.com/anomalyco/blood/blob/v0.0.30/docs/windows-bootstrap.md), [native UI](https://github.com/anomalyco/blood/blob/v0.0.30/docs/guide/ui.md), [decimal](https://github.com/anomalyco/blood/blob/v0.0.30/pkg/decimal/README.md), [rational](https://github.com/anomalyco/blood/blob/v0.0.30/pkg/rational/README.md), [math typesetting](https://github.com/anomalyco/blood/blob/v0.0.30/pkg/math/tex/README.md).
