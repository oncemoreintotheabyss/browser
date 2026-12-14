# `currentcolor` and relative lengths inside functions are resolved when computed

A declaration that does not parse, but would with `currentcolor` and the relative units known (`color-mix(in srgb, currentcolor 20%, transparent)`, `rgb(from currentcolor r g b / 50%)`, `opacity: calc(1em / 20px)`), is checked by parsing it with a placeholder color and placeholder lengths; if that works it is kept as an `UnparsedValue`, as `var()` is, and parsed again when the element is computed, with `currentcolor` the element's `color` (the parent's in `color` itself) and the element's font and viewport for relative units (the parent's font in the font properties).
The two are task-local values (`ColorParser.currentColor`, `CalculationEvaluator.relativeLengths`), read only on those paths.
The computed value is then an absolute color, so a child that inherits it gets the color, not the expression: the spec keeps `currentcolor` in a computed `color-mix()`, which differs only for an inherited non-`color` property, and no inherited color property besides `color` exists yet.
Rejected: a new `SpecifiedValue` case for color expressions, which adds a case to a public enum the engine wiring may switch over.
A declaration invalid both ways is dropped at parse time as before; one that parses only with an element is "invalid at computed-value time" if it fails then.
