# Style

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The style stage of the rendering pipeline, between the DOM and Layout: parsing declarations into typed values, reading stylesheets, matching their rules against a `DOMTree`, the cascade of [CSS Cascading and Inheritance 5](https://drafts.csswg.org/css-cascade-5/), inheritance, computed values, and building the `StyledTree` of `StyleOutput` that Layout consumes.

Not here: tokenizing and parsing CSS syntax (`CSSParser`), selectors (`Selectors`), used values and anything that needs layout (`Layout`), fetching stylesheets.

## Contract

Consumed: `CSSParser` (rules, declarations, component values), `Selectors` (selector lists, matching, specificity, bucket keys), `DOM` (`DOMTree`, `NodeID`), and `StyleOutput` (`ComputedStyle`, `StyledTree`).

Exposed:

- `DeclarationParser.parse(_:)`: a `CSSDeclaration` to the longhands it sets (`PropertyDeclaration`: a `PropertyID` and a `DeclaredValue`), empty when the declaration is invalid.
- `PropertyID`, `LogicalProperty`, `LogicalSide`, `SpecifiedValue`, `SpecifiedLength`, `LengthUnit`, `GeneratedContent`, `CSSWideKeyword`, `UnparsedValue`: the specified values, as plain data.

- `Stylesheet(parsing:origin:)`: a stylesheet's style rules flattened in order (`StylesheetItem`: `StyleRule` or a `@layer` statement), each `StyleRule` with resolved `SelectorList`, `CascadeDeclaration`s, `LayerName`, and `@media` conditions; `imports` (`ImportRule`) for a future loader. `Stylesheet.declarations(ofStyleAttribute:)`.
- `MediaQueryList`, `MediaQuery`, `MediaCondition`, `MediaFeatureTest`, `MediaEnvironment`: media queries and what they are evaluated against.
- `CascadeOrigin`: user agent, user, author.

## Conformance

Declarations and stylesheets are covered by hand-written fixtures: `Tests/Fixtures/Declarations/` holds pairs of `<name>.css`, a declaration list, and `<name>.parsed`, what each declaration parses to; `Tests/Fixtures/Stylesheets/` holds stylesheets and what they read to. `STYLE_RECORD_FIXTURES=1 script/test` records the `.parsed` file of a new fixture; read it before committing it.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### Stylesheets are flattened when read; `@media` and layer order wait for the document

Nesting, `@supports`, and `@namespace` do not depend on the document, so reading a stylesheet resolves them: a `Stylesheet` is a flat list of style rules with `&` already replaced (`parseNestedSelectorList` then `replacingNestingSelector`, as `Selectors` asks), and a nested declarations rule takes its parent's selectors (CSS Nesting 1, section 5: it "matches the exact same elements and pseudo-elements as its parent style rule, with the same specificity behavior"). `@media` conditions and `@layer` statements are kept in order, because the layer order can depend on which media queries match (CSS Cascading and Inheritance 5, section 6.4.3). Rejected: keeping the rule tree, which every consumer would walk the same way.

### At-rules without a cascade effect here are dropped

`@font-face`, `@keyframes`, `@page`, `@property`, `@counter-style`, `@container`, `@scope`, `@starting-style`, and unknown at-rules are dropped with their contents. `@container` and `@scope` hold style rules, but applying them needs layout and scoping roots; dropping them is what a browser that does not support them does. `@import` is a seam: its URL, layer, and media are kept in `Stylesheet.imports`, and a loader passes each fetched stylesheet in before the importing one. `<link rel=stylesheet>` is the same seam on the document side.

### Media features have fixed answers but the viewport

`MediaEnvironment` carries the viewport size and resolution; every other feature answers for a color screen with a fine pointer that can hover, a light color scheme, no user preferences, and `scripting: none` (there is no script engine in the pipeline yet, so `<noscript>` content is shown, as HTML's UA stylesheet implies).

### The package is `Style`, and no type in it is named `Style`

Neither Foundation nor SwiftUI declares a type named `Style` (checked by compiling a reference to one against both), so `import Style` next to them is unambiguous. No type here takes the module's name either, for the reason `StyleOutput` gives: a type named like its module makes `Style.X` mean a member of the type.

### Only the colors that resolve to sRGB are parsed

CSS Color 4, section 4.1, lists "the colors that resolve to sRGB": hex colors, `rgb()`, `rgba()`, `hsl()`, `hsla()`, `hwb()`, and named colors; with `transparent`, `currentcolor`, and the system colors, that is what `<color>` accepts here. `lab()`, `lch()`, `oklab()`, `oklch()`, and `color()` compute to colors in their own spaces, which `StyleOutput.AbsoluteColor` cannot hold without gamut mapping (section 14), so a declaration using them is invalid and dropped. Rejected: converting them and clipping to sRGB, which gives wrong colors silently. Revisit when `AbsoluteColor` gets a color space.

### System colors are fixed light-scheme colors, resolved at parse time

Section 6.2 allows fixed values "which do not reflect customisation or theming choices made by the user", and there is no dark scheme yet. The values are the ones Chromium and WebKit use in a light scheme where they agree; the deprecated keywords of Appendix A map to the system color it names.

### Shorthands set every longhand; the ones a value leaves out are `initial`

Every shorthand's definition says omitted longhands are reset to their initial values, and the CSS-wide keyword `initial` says exactly that, so a shorthand parses to one `DeclaredValue` per longhand, using `.cssWide(.initial)` for the omitted ones. No property needs its initial value spelled out a second time as a specified value.

### Values are kept unresolved until computed

`SpecifiedLength` is a sum of amounts per unit plus a percentage, so `2em`, `50%`, and `calc(100% - 2em)` are one type, and `em` resolves against the element the value ends up on. `calc()` is evaluated while parsing as far as it is linear (sums, and products and quotients by numbers); `min()`, `max()`, `clamp()`, and the other math functions are not supported and make a declaration invalid.

### Logical properties are their own longhands until the element's writing mode is known

`margin-inline-start` and its kind are `PropertyID.logical`, mapped onto physical longhands once `writing-mode` and `direction` are computed for the element, as CSS Logical Properties 1, section 4, requires (they cascade with the physical ones in the same logical property group).

### Keywords outside `StyleOutput` are matched and then dropped or mapped

`font-variant` in `font`, `white-space-trim` in `white-space`, `text-wrap-style` in `text-wrap`, and every `background` part but the color are matched against their grammar, so an invalid shorthand is still dropped, and then discarded because `StyleOutput` has nowhere to put them. Generic font families `StyleOutput` has no case for (`math`, `ui-serif` and the other `ui-` families, `generic()`) are left out of the family list, which is what font matching would do with them anyway. `word-break: break-word` is `normal` (its effect on `overflow-wrap` cannot be expressed). `font-style: left` and `right`, `font-size: math`, `display: ruby` and `run-in`, and `content` images, counters, and `leader()` are not supported and make their declaration invalid.
