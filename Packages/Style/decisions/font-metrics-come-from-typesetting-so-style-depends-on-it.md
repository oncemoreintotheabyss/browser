# Font metrics come from `Typesetting`, so `Style` depends on it

`ex`, `cap`, `ch`, `ic`, their root forms, and `lh` under `line-height: normal` use the first available font's metrics (CSS Values 4, section 6.1.1) as `Typesetting` measures them: x-height and cap height from `TextMeasuring.metrics(of:)`, `ch` and `ic` as the max-content widths of "0" and "水", and `normal` as ascent plus descent plus line gap (what `Typesetting` and Layout use for it).
`FontMetricsTable` measures each font once at 100 pixels and keeps its metrics as multiples of the size, behind a `Mutex`; an element's font is looked up once, after its font properties are computed.
The dependency runs `Style` → `Typesetting` → `DisplayList`; nothing in `Typesetting` knows `Style`, and `Layout` depends on both without a cycle.
`StyleResolver` takes any `TextMeasuring`, so tests pass `FixedWidthTextMeasurer` (the Ahem numbers: x-height and cap height 0.8em, every character 1em, `normal` 1em) and stay the same on every machine; without one, `FontMetrics.fallback` is used as before, so existing callers are unchanged.
`print-styles` passes `TextMeasurer()`.
Rejected: a protocol of `Style`'s own that the engine adapts to `Typesetting`, which is a second protocol for what `TextMeasuring` already says, and an adapter every caller would write.
Known limits: `ic` measures "水" with font fallback, where the spec wants 1em when the first available font lacks the glyph; media queries' font-relative units still use the fallbacks (`MediaEnvironment` has no measurer).
