# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Style parses and computes the grid properties, with repeat(), minmax(), fit-content(), and the grid-row, grid-column, and grid-area shorthands.
- Added box-shadow and text-shadow.
- Added linear, radial, and conic gradients, repeating or not, as background images.
- Added background-image, -position, -size, -repeat, -origin, and -clip, the full background shorthand, and image URLs relative to their stylesheet.
- Added border-radius and the four corner radius properties.
- Added text-decoration and its longhands, and HTML's underlines and line-throughs in the user agent stylesheet.
- Style parses and computes the flex properties and the flex, flex-flow, and gap shorthands.
- Added InteractionState, which turns the hovered, pressed, focused, and target elements into the states :hover, :active, :focus, :focus-within, :focus-visible, and :target match, and RuleSet.usesState.
- Percentages inside min(), max(), clamp(), round(), mod(), rem(), hypot(), abs(), and sign() compute to a LengthPercentage.expression that layout resolves, instead of making the declaration invalid.
- Style computes letter-spacing, word-spacing, tab-size, and line-break.
- Added color-scheme, a dark color scheme for light-dark(), the system colors, and prefers-color-scheme, from MediaEnvironment.preferredColorScheme, and StyledDocument.canvasColor.
- Added img width and height attributes as presentational hints, and marking img elements as replaced elements with the caller's images.
- Fixed the SendableMetatypes warning in PropertyCopier by requiring the copied value type's metatype to be Sendable.
- Faster styling: class lists split on bytes, and the style cache hashes a parent once per run of siblings: about 18% on the benchmark page.
- Linked stylesheets: `<link rel=stylesheet>` (with `media`) and `@import` (with media, `layer()`, and `supports()`) are loaded through `StylesheetLoading`, a protocol the caller implements, and take their place in the cascade.
- Counters: `counter-reset` (with `reversed()`), `counter-increment`, `counter-set`, and `counter()` and `counters()` in `content`, with CSS Lists 3's inheritance and nesting and the implicit `list-item` counter. List items get `::marker` nodes with their marker string; HTML's `ol start`, `reversed`, `type`, and `li value` are honored.
- `list-style-type`, `list-style-position`, and the `list-style` shorthand, computed into `StyleOutput`'s new properties, with HTML's list styles in the user-agent stylesheet.
- `ex`, `ch`, `cap`, `ic`, their root forms, and `lh` under `line-height: normal` use the first available font's metrics from `Typesetting` when `StyleResolver` is given a `TextMeasuring`; `print-styles` measures with the system's fonts.
- CSS Color 4 and 5: `lab()`, `lch()`, `oklab()`, `oklch()`, `color()` with every predefined space, relative colors, `color-mix()`, and `light-dark()`, converted to sRGB with the spec's gamut mapping. `currentcolor` inside a color function and math functions that need the element's font are resolved when computed. web-platform-tests' color parsing files run under the ratchet: 11038 of 11055 cases pass. Keywords compare in ASCII case only, so a Kelvin sign is not a `k`.
- CSS Values 4's math functions: `min()`, `max()`, `clamp()`, `round()`, `mod()`, `rem()`, `abs()`, `sign()`, the trigonometric and exponential functions, and the numeric constants, type-checked as the spec says, evaluated while parsing where they can be and with the element's font and viewport otherwise. web-platform-tests' math function files run under the ratchet: 1178 of 1303 cases pass.
- web-platform-tests' `css/css-cascade` layer files (`layer-basic`, `layer-important`, `layer-vs-inline-style`) run from the pinned checkout: 47 of 47 cases pass.
- `print-styles`, the command-line tool of milestone E-3: an HTML file in, each element with its computed style out, readable or as `StyleOutput` JSON.
- An ancestor Bloom filter rejects selectors whose ancestors cannot be there before matching them, and `script/benchmark` times styling a large page: 11.7 µs per element before the filter, 7.6 after.
- web-platform-tests' CSS3 Selectors suite (`css3-modsel-*`) runs through the cascade under a ratchet: 190 of 222 cases pass. `:checked` matches from content attributes.
- The cascade and computed values: a `StyleResolver` matches bucketed rules against a `DOMTree` through `DOMSelectorTree`, cascades by origin, importance, `style` attribute, layers, specificity, and order with every CSS-wide keyword, substitutes `var()`, computes every `StyleOutput` property, and builds a `StyledDocument` with `::before` and `::after`. The HTML user-agent stylesheet, `style` elements, and a readable dump.
- Stylesheets read into flattened style rules: selectors through `Selectors` with CSS Nesting resolved, `@media` kept as conditions and evaluated against a `MediaEnvironment`, `@supports` evaluated, `@layer` blocks and statements, `@namespace`, and `@import` kept for a loader.
- Declarations parse into typed specified values for every `StyleOutput` property, the flow-relative properties, `content`, and custom properties, with shorthands expanded, CSS-wide keywords, `var()` kept for later, and invalid declarations dropped.
- Generated the Style package.
