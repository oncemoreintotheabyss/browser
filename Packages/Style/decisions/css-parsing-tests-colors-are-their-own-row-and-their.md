# css-parsing-tests' colors are their own row, and their unclamped Lab lightness is not followed

The `color_*.json` files test CSS Color's grammar, not CSS Syntax, so they are run here and reported as `css-parsing-tests color`, not added to `CSSParser`'s `css-parsing-tests` row, which leaves them out.
The files expect `lab(110 0 0)` and `lch(10 -112.5 0)` to be kept as written; CSS Color 4, sections 9.2 and 9.3, clamp lightness to its range and chroma to zero or more at parsed-value time, which `ColorFunction` does.
Those cases are upstream errata (`Tests/UpstreamErrata/css-parsing-tests/`), checked against the clamped serialization: the spec text is the evidence, web-platform-tests' `css/css-color/parsing/color-valid-lab.html` expects the same, and the upstream issue is CourtBouillon/css-parsing-tests#15.
The errata were generated from the files by clamping each expected serialization, not from `ColorSerialization`'s output, so they do not just restate what we do.
Rejected: dropping the clamp to pass them, which would change how such colors render.
Rejected: leaving them as expected failures, which counted a spec-conforming result as ours to fix.
A hue is normalized to [0, 360) when serialized (section 4.3), as the files expect.
