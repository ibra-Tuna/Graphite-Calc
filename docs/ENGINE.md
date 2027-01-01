# Native Blood calculation core — development status

The package contains actual Blood source, not JavaScript nor a webview. It uses the official Blood standard library and the first-party `rational` package, pinned to Blood 0.0.30 release commit c28f09053cb2fdabfd3bd6ee6aa8222ad3614309 (integrity in package.lock).

## Public integration

- `engine.evaluate(expr, degrees, ans)`: Scientific evaluation, default 10 significant displayed digits.
- `engine.standard(expr, ans)`: Standard relative percentages.
- `engine.evaluate_with_ans(expr, degrees, ans, ans_exact, digits, standard)`: precision-aware calculator evaluation with exact retained Ans. The result contains `ok`, `text`, `exact`, `value` and `binary64_available`. Exact rational operations keep the canonical numerator/denominator string in `exact`, independently of display rounding. Keep that string when using Ans or continuing computations. Do not use the numeric value when `binary64_available` is false. Approximate/transcendental results have empty exact string.
- `engine.graph_with_ans(expr, degrees, x, ans)`: binary64 sampling with Ans; `engine.graph(expr,degrees,x)` defaults Ans to zero.
- `engine.tool(mode,input,degrees,ans)`: Standard, Scientific, Programmer, Equation solver, Matrices, Statistics, Unit converter and Date math. The Graphing mode calls graph sampling directly.

Tool protocols are compact internal adapters (not a requirement to expose CSV syntax to the UI):

| Mode | Example input |
| --- | --- |
| Programmer | `8,16,FF,+,1`; word bits 8/16/32/64, radix 2/8/10/16; decimal/hex/octal/binary result text |
| Equation | `1,-5,6` for ax²+bx+c=0 |
| Matrix | `det;1,2;3,4`, or `multiply;1,2;3,4|1,0;0,1` |
| Statistics | `sample;1,2,3` or `population;1,2,3` |
| Units | `temperature,c,f,100`; `currency,USD,LBP,1,90000` (manual rate) |
| Date | `add,2024-01-31,1,months`, or `diff,2024-01-01,2024-01-10` |

## Numerical model and known parity boundaries

- Exact literals, basic arithmetic, integer powers, factorials (0–500), percentages, rational rounding and canonical Ans use bounded arbitrary-precision rational arithmetic. The literal/result decimal exponent limit is ±5000; power exponent limit is ±10000, also constrained by the rational component bit cap (35,000 bits). Exact rational arithmetic is not identical to Decimal.js's 36-digit intermediate rounding in every chained calculation.
- Expressions containing transcendental functions, irrational constants or fractional exponents use Blood's binary64 math. Results have 8–15 meaningful displayed significant digits; this is not the reference app's full 36-digit internal transcendental precision. Graph sampling intentionally uses binary64 and reports invalid/out-of-range values as errors.
- Binary64 tools (matrix operations, equation roots, statistics and conversion) are not arbitrary-precision solvers; extreme or ill-conditioned inputs may lose precision. Programmer operations preserve all 64 bits exactly. Date math uses the Blood standard library's checked Gregorian arithmetic. Currency rates are always manual and must be positive.
- Raw parser supports arithmetic text and common Unicode operators; complete LaTeX input/paste conversion and graph discontinuity handling belong to later rendering/UI parity work.
- Exact mixed calculations requiring an approximate value outside binary64 range return an error, rather than silently treating huge/tiny Ans as zero or infinity.

## Verification

From this package directory, with Blood 0.0.30:

```sh
blood check --all-errors
blood test --engine native
blood test --engine vm
blood lint
```

Actual Linux x86-64 native tests using Clang 19.1.7 passed **21/21 groups**, including reference scalar expressions/domain errors, exact decimal/large result bounds and retained Ans, standard percentages, graph/named quadrant cases, programmer wrapping and unary operations, equation roots, 2/3-dimensional matrices, sample statistics, unit conversions, and Gregorian month-end/leap-day operations. Compiler check passed. Earlier integrated groups and the standalone rational tests also passed the Blood VM. These tests do not establish Windows GUI functionality, installer behavior, or complete parity with the browser application. The UI must preserve and consume the canonical Ans and binary64-availability flag.
