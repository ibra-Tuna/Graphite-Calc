# Native vector-path mode icons

Native Blood canvas renderer for Graphite Calc's original approved v2.1 nine-mode SVG icon pairs. The source paths are converted into 77 matched line, quadratic Bézier, and cubic Bézier segments. Every endpoint and control coordinate is linearly interpolated between the corresponding rest/active coordinates; the midframe geometry is a genuinely different path, not a rotated or translated static drawing.

Mode indexes: 0 Standard, 1 Scientific, 2 Programmer, 3 Graphing, 4 Equation solver, 5 Matrices, 6 Statistics, 7 Unit converter, 8 Date math.

## Integration

Copy `src/icon_geometry.blood`, `src/interpolation.blood`, and `src/native_icons.blood` into the app's Blood source tree. Existing `ui` dependency is sufficient. The caller owns animation state and a square canvas:

```blood
let target = if s.mode == i { 1.0 } else { 0.0 }
let progress = if s.motion { v.spring("icon$i", target, motion.REFLOW) } else { target }
v.canvas("icon$i", ui.Size {w:24.0,h:24.0}) { mut c,_ =>
    native_icons.draw_icon(mut c,i,progress,p.text,24.0)
}
```

Use the app's actual motion preference field name. For reduced motion, snap progress to target (and preserve native OS reduced-motion behavior). Do not layer an unrelated transform animation to represent path morphing.

No image assets are downloaded, rendered, swapped, rotated or rasterized. Shapes are native line/quadratic/cubic strokes with round caps. The `segment` API provides individual interpolated path controls for tests. Out-of-range mode or segment indexes return no segment; spring overshoot is safely clamped.

## Reproducibility

`scripts/Generate-ModeIcons.py` converts the preserved original path pairs in `assets/mode-icon-paths.json` directly into the geometry table, then validates identical command topology and coordinate bounds. It does not modify the original SVG source or the other two native files.

Run `python scripts/Generate-ModeIcons.py --check` from the repo root. Run `blood check .` and `blood test --engine native .` in `native` with the pinned Blood 0.0.30 compiler. Tests assert each of nine icons changes a local segment length (proving the change is not just global rotation/translation), verify exact intermediate cubic controls, clamp behavior, and native canvas stroke emission.

Current verification: pinned Blood 0.0.30 compiler check passed; VM executed and passed all four test groups. Native Linux + Clang 19 canvas smoke passed 1/1, including real `ui.canvas.Ctx` stroke emission in all three progress stages for each of the nine modes with no dropped strokes. Windows visual and DPI verification remain separate.
