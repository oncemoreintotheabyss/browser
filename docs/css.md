# CSS

From stylesheets to a computed style for every element. Packages: `CSSParser`, `Selectors`, `Style`, `StyleOutput`. Back to [the system map](SYSTEM.md).

## What works

- **Parsing.** `CSSParser` implements CSS Syntax Level 3: the tokenizer, component values, stylesheets, rules, and declarations, including nesting. Source positions are kept everywhere. Deeply nested input is cut off at 128 levels, so hostile CSS cannot overflow the stack.
- **Selectors.** `Selectors` parses Selectors Level 4 (including `:is()`, `:where()`, `:not()`, `:has()`, `:nth-child(… of S)`, `:lang()`, `:dir()`, `:state()`, and CSS Nesting's `&`), computes specificity, and matches right to left against any tree through a protocol, so it does not depend on the DOM package.
- **The cascade.** `Style` builds a styled tree from a `DOMTree`: a user-agent stylesheet written from the HTML standard's rendering section, `<style>` elements and `style` attributes, origins, importance, cascade layers, specificity, scope proximity, and order. `@media` (Media Queries 4), `@supports`, `@layer`, `@namespace`, and `@scope` work.
- **Linked and imported stylesheets.** `<link rel=stylesheet>` and `@import` (with media, `supports()`, and layers) load through a loader protocol the caller implements, so `Style` itself does no networking. The Swift engine fetches them through Fetch, and `CSSParser` decodes their bytes; `line-height: normal` and the font-relative units use real font metrics when given a text measurer, as the Swift engine does.
- **Values.** Every property `StyleOutput` carries, plus logical properties and the common shorthands; lengths in every unit, with `ex`, `ch`, `cap`, and `ic` from the font's real metrics; every math function of CSS Values 4 (`calc()`, `min()`, `max()`, `clamp()`, `round()`, the trigonometric functions, and the rest), with percentages inside `min()`, `max()`, `clamp()`, and the stepped functions resolved at layout; every color syntax of CSS Color 4 and 5, including `lab()`, `oklch()`, `color()`, relative colors, `color-mix()`, `light-dark()`, and `device-cmyk()` (converted naively, since no color profile is loaded), mapped into sRGB; `color-scheme`, `prefers-color-scheme`, and system colors in a light or dark scheme, following the preference the engine passes in; custom properties with `var()`; all six CSS-wide keywords; counters and `::marker` content.
- **The contract.** `StyleOutput` is the plain-data styled tree Layout reads: computed values in CSS pixels, with styles shared between elements where they are identical.
- **A tool.** `print-styles` prints each element's computed style.

## Conformance

These suites run:

- css-tokenizer-tests.
- css-parsing-tests: component values, An+B, and colors.
- Selectors: the WPT files run from the checkout.
- WPT `css3-modsel-*` and `css3-selectors-lang-*`, through the cascade.
- WPT cascade layer tests.
- WPT `css-values` math functions.
- WPT `css-color` parsing.
- WPT `css-contain` `contain` parsing.
- WPT `css-cascade`, `css-color`, `css-contain`, and `css-values` pages that check computed style, run whole in JavaScriptCore.

How many pass is on [the conformance site's CSS page](https://oncemoreintotheabyss.github.io/spec/css/).

The css-parsing-tests failures follow a 2021 draft that has since changed. The color files' Lab and LCH colors out of range, which the files keep and CSS Color 4 clamps, are upstream errata, checked against the clamped serialization.

## What does not work yet

- A percentage inside a trigonometric or exponential function (`sin(50%)`).
- Colors are mapped into sRGB, because the display list is sRGB only; nothing is shown in a wider gamut.
- `::first-line`, `::first-letter`, and anything that depends on user interaction (`:hover`, `:focus`), since nothing feeds the selector state yet.
- `contain`: size, layout, paint, and style containment apply, but a `reversed` list still counts items inside a style-contained element when it finds its first number ([#1282](https://github.com/oncemoreintotheabyss/browser/issues/1282)).
- Backgrounds beyond a color, the flow-relative corner radii (`border-start-start-radius` and the rest), and other properties `StyleOutput` does not carry yet.
- Some properties are parsed and cascaded, so `@supports` and `element.style` know them, but have no place in `StyleOutput` yet and do nothing: `will-change` and `page`.
- The scroll-driven animation properties, `scroll-timeline`, `view-timeline`, `timeline-scope`, `animation-range`, and their longhands, are computed for `getComputedStyle()`, but nothing animates by them.
- CSS Speech 1's properties, `speak`, `voice-family`, `pause`, `cue`, and the rest, are computed for `getComputedStyle()`, but nothing speaks; the values that need a voice to resolve, such as `voice-pitch` and `voice-volume`, are kept as written.
- The filter primitives' `flood-color`, `flood-opacity`, `lighting-color`, and `color-interpolation-filters` are computed, but nothing filters.
- `overflow-anchor` decides what may keep the page's vertical scrolling in place when the page is laid out again, but not that of other scroll containers ([#3868](https://github.com/oncemoreintotheabyss/browser/issues/3868)).
- `text-size-adjust` is computed, but nothing inflates text.
- MathML's `math-style`, `math-shift`, and `math-depth` are computed, and `font-size: math` scales by `math-depth` without reading a font's MATH table. The MathML package places fractions and scripts by them, but no page's math reaches it yet ([#433](https://github.com/oncemoreintotheabyss/browser/issues/433)).
- `scrollbar-width: none` on the root element hides the page's scroll indicators, but `thin`, `scrollbar-color`, and both properties on any other scroll container do nothing: SwiftUI's indicators have one thickness and color, and the engine draws none of its own.
- `overscroll-behavior`, its longhands (the flow-relative ones mapped onto `overscroll-behavior-x` and `-y`), and `overscroll-container-type` are computed. `none` and `chain` on the root element stop the bounce of a page that fits its view, and nothing else reads them: SwiftUI cannot stop the bounce of a page that scrolls ([#3844](https://github.com/oncemoreintotheabyss/browser/issues/3844)).
- Scroll Snap 1's `scroll-snap-type`, `scroll-snap-align`, `scroll-snap-stop`, `scroll-margin`, `scroll-padding`, and their longhands (the flow-relative ones mapped onto the physical ones) snap the page's vertical scrolling, but not other scroll containers or the horizontal axis, so carousels do not snap ([#3849](https://github.com/oncemoreintotheabyss/browser/issues/3849)).
- Scroll Snap 2's `scroll-initial-target` decides where a page opens scrolled, less the target's `scroll-margin` and the root's `scroll-padding`, but not where any other scroll container starts ([#3841](https://github.com/oncemoreintotheabyss/browser/issues/3841)).
- Motion Path's `offset-path`, `offset-anchor`, `offset-distance`, `offset-position`, and `offset-rotate` move a box along a ray, a basic shape, or the edge of its containing block, but not along an SVG shape named by a URL.
- The transition and animation times are parsed, but nothing applies them: no transitions or animations.
- `transform` and `scale` move boxes about their `transform-origin`, but `translate` ([#3589](https://github.com/oncemoreintotheabyss/browser/issues/3589)) and `rotate` ([#2400](https://github.com/oncemoreintotheabyss/browser/issues/2400)) are not parsed, and `getComputedStyle()` gives an origin's percentages, not pixels ([#4314](https://github.com/oncemoreintotheabyss/browser/issues/4314)). 3D transform functions are not parsed ([#2426](https://github.com/oncemoreintotheabyss/browser/issues/2426)).
- Container queries: no element is a query container, so the container query units (`cqw` and the rest) always resolve against the viewport.

## Decisions worth knowing

- **The current spec draft has an omission.** Read literally, CSS Syntax's "consume a block's contents" loses every style rule's declarations. `CSSParser` works around it.
- **Bucketing and a Bloom filter.** Rules are filed by their rightmost selector, and an ancestor Bloom filter skips descendant matches that cannot succeed. Together they took a 17,000-element page from about 235 ms to about 130 ms in a release build.
- **HTML's presentational hints live in the user-agent stylesheet**, not in a separate origin.
- **Default monospace text is 16px** where browsers use 13px. Known and tracked.

## Read more

- `Packages/CSSParser/AGENT.md`, `Packages/Selectors/AGENT.md`, `Packages/Style/AGENT.md`, `Packages/StyleOutput/AGENT.md`
- Issues 11, 146, 182, 224
