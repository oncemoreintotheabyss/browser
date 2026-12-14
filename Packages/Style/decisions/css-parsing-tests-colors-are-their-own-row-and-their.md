# css-parsing-tests' colors are their own row, and their unclamped Lab lightness is not followed

The `color_*.json` files test CSS Color's grammar, not CSS Syntax, so they are run here and reported as `css-parsing-tests color`, not added to `CSSParser`'s `css-parsing-tests` row, which leaves them out.
The files expect `lab(110 0 0)` and `lch(10 -112.5 0)` to be kept as written; CSS Color 4, sections 9.2 and 9.3, clamp lightness to its range and chroma to zero or more at parsed-value time, which `ColorFunction` does.
Those cases stay expected failures.
Rejected: dropping the clamp to pass them, which would change how such colors render.
A hue is normalized to [0, 360) when serialized (section 4.3), as the files expect.
