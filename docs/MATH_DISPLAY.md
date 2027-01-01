# Native mathematics display helper

Blood 0.0.30, using official `math.tex` and `ui` packages pinned in `src/package.lock`. The helper is separate from the calculator evaluator: it only formats the supported infix input language into safe, generated TeX. It never passes arbitrary user TeX or macros to the typesetter.

## UI integration

Copy `src/math_display.blood` into the application's Blood source tree. Keep the existing `ui` native dependency and add:

```blood
Dep { name: "math.tex", source: .Blood }
```

Regenerate and commit the application package lock with `blood pkg lock`.

Call inside the native UI's expression panel:

```blood
math_display.draw_expression(mut v, expression, ink, available_width, 24.0)
```

The helper owns a right-aligned, size-limited native row. Complete supported inputs produce genuine `math.tex` box layout using native glyph-text and rectangle paint marks. Fraction rules, superscripts, and radicals are rendered without HTML or a browser. Unsupported, incomplete, invalid, overly large, or excessively small fitted expressions fall back to ordinary native text. Keep the actual editable expression field available for keyboard input and accessibility.

Rendered mathematical semantics follow the evaluator's infix precedence and right-associative powers. Grouping, unary signs, decimal/scientific notation, factorials, %, modulus, implication by adjacency, `sqrt`, `cbrt`, `inv`, absolute values, common trigonometric/logarithmic functions, and the `Ans`/pi/tau/phi constants are handled.

## Current caveat

Native layout uses deterministic `math.tex` fallback metrics. The UI painter uses the host regular text face, not an embedded OpenType MATH font and not direct glyph-id shaping. Common italic Latin Unicode mathematical codepoints are converted to regular Latin glyphs for reliable host font coverage. Stretchy glyph shapes and text baseline/spacing are approximate; actual Windows screenshots and high-DPI verification are required before claiming KaTeX-quality visual parity. Fraction rules are native rectangles; diagonal rules use overlapping small native rectangles.

## Verification

Compiler checks passed for the combined renderer and tests. Pure source subset tested separately with the same source and pinned `math.tex` dependency:

- Native Blood + Clang 19: 3/3 tests executed and passed: conversion semantics, raw-TeX rejection/fallback, and real typeset glyph/rule geometry.
- VM: conversion and fallback groups passed; actual typesetting refused VM host effects, so native tests were used.

Native paint-mark test also passed 1/1 using the actual `ui.View` and the generic UI rendering call, verifying at least four glyph-text marks and a rule mark. All four native test groups passed. Windows runtime/rendering remain separate from local Linux compilation and layout tests.

Official API: https://github.com/anomalyco/blood/blob/v0.0.30/pkg/math/tex/README.md
