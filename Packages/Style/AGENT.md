# Style

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The style stage of the rendering pipeline, between the DOM and Layout: parsing declarations into typed values, reading stylesheets, matching their rules against a `DOMTree`, the cascade of [CSS Cascading and Inheritance 5](https://drafts.csswg.org/css-cascade-5/), inheritance, computed values, and building the `StyledTree` of `StyleOutput` that Layout consumes.

Not here: tokenizing and parsing CSS syntax (`CSSParser`), selectors (`Selectors`), used values and anything that needs layout (`Layout`), resolving URLs and fetching stylesheets (the caller's `StylesheetLoading`).

## Contract

Consumed: `CSSParser` (rules, declarations, component values), `Selectors` (selector lists, matching, specificity, bucket keys), `DOM` (`DOMTree`, `NodeID`), `Infra` (ASCII lowercase, ASCII whitespace bytes), `StyleOutput` (`ComputedStyle`, `StyledTree`), and `Typesetting` (`TextMeasuring`, `FontRequest`, `FontMetrics`, `Paragraph`, for font metrics).

Exposed:

- `DeclarationParser.parse(_:)`: a `CSSDeclaration` to the longhands it sets (`PropertyDeclaration`: a `PropertyID` and a `DeclaredValue`), empty when the declaration is invalid.
- `PropertyID`, `LogicalProperty`, `LogicalSide`, `SpecifiedValue`, `SpecifiedLength`, `LengthUnit`, `GeneratedContent`, `CSSWideKeyword`, `UnparsedValue`: the specified values, as plain data.
  `UncarriedProperty`: a longhand parsed and cascaded with no place in `StyleOutput` yet (`PropertyID.uncarried`), registered in `PropertyRegistry.uncarriedDefinitions`.
- `CalculationNode`: a math function's calculation tree, as plain data, for the parts of a `SpecifiedLength` (`calculations`) that are resolved when computed.

- `Stylesheet(parsing:origin:)`: a stylesheet's style rules flattened in order (`StylesheetItem`: `StyleRule`, a `@layer` statement, or a `KeyframesRule`, an `@keyframes` rule's name and `Keyframe`s for animations), each `StyleRule` with resolved `SelectorList` (forgiven items of `:is()` and `:where()` keep their text from the stylesheet), `CascadeDeclaration`s, `LayerName`, and `@media` conditions; `imports` (`ImportRule`, with its `position` among the items) when not loaded.
  `Stylesheet.declarations(ofStyleAttribute:)`.
- `StylesheetLoading` (the loader protocol callers implement: `loadStylesheet(url:baseURL:) async -> FetchedStylesheet?`), `FetchedStylesheet`, `Stylesheet.load(parsing:origin:url:loader:) async` (a stylesheet with its `@import`s loaded in place), `DocumentStylesheets.authorStylesheets(in:document:loader:) async` (`style` and `link rel=stylesheet` in tree order), and `StyleResolver.styleDocument(_:document:environment:stylesheets:textMeasurer:loader:) async`.
- `MediaQueryList`, `MediaQuery`, `MediaCondition`, `MediaFeatureTest`, `MediaEnvironment`: media queries and what they are evaluated against.
  `MediaEnvironment.preferredColorScheme` (`ColorScheme`, `.light` by default) is the user's preferred color scheme.
  `ColorSchemeValue`: a computed `color-scheme`.
- `CascadeOrigin`: user agent, user, author.
- `StyleResolver(stylesheets:environment:textMeasurer:)`: the rules of a list of stylesheets, as a `RuleSet`; `style(_:document:states:)` styles a `DOMTree` document into a `StyledDocument`.
  `StyleResolver.styleDocument(_:document:environment:stylesheets:textMeasurer:)` does it all with the user-agent stylesheet and the document's `style` elements.
  `textMeasurer` (any `Typesetting.TextMeasuring`, default nil) gives the font-relative units real metrics: pass `TextMeasurer()` in the browser, `FixedWidthTextMeasurer()` in tests.
- `StyledDocument`: the `StyledTree`, `node(for:)` from a styled node back to its DOM `NodeID` (`StyledNodeOrigin.node` is an index into `nodes`), `styledNode(for:)`, `style(of:)`, `customPropertyValue(_:of:)` and `ownPropertyValue(_:of:)` (`color-scheme`, `content`, `page`, the speech longhands, and the scroll-driven animation longhands, which `ComputedStyle` does not carry, named by `isOwnProperty(_:)`), `colorScheme` (the root's used color scheme), `canvasColor` (`Canvas` in that scheme, for Paint), and `dump(dom:)`, the readable form.
  `imageElements(in:)` lists the HTML `img` elements, and `markImages(in:content:)` makes them replaced elements showing what the caller loaded (`StyleOutput.ReplacedContent`); an `img`'s `width`, `height`, `align`, and other presentational attributes are already in its style (`EmbeddedHints`).
  `objectElements(in:)` lists the HTML `object` elements with a `data` attribute that is not empty, and `markObjects(in:content:)` makes replaced the ones the caller gives content for (those whose `data` is an image), leaving the rest showing their fallback content; their `width` and `height` are presentational hints too.
  When `MediaEnvironment.scripting` is `enabled` or `initialOnly`, styling makes every HTML `canvas` replaced by itself: nothing to draw, and its `width` and `height` attributes (300 by 150 by default) as its natural size; with `none` a `canvas` shows its fallback content.
  It also gives every HTML `td`, `th`, `col`, and `colgroup` its `TableSpan`, from `colspan`, `rowspan`, and `span`.
  Every text-entry `input` (text, search, tel, url, email, password, or an unknown type) and every `textarea` is replaced too, with nothing to draw and a natural size in its own font: `size` (20) characters by one line, or `cols` (20) by `rows` (2).
- `Stylesheet.userAgentHTML`, `DocumentStylesheets.authorStylesheets(in:document:loaded:)`, which needs no waiting: `loaded` is the `LoadedStylesheets` that `DocumentStylesheets.load(in:document:loader:)` gave before, and without it linked stylesheets and `@import`s are left out.
- `DOMSelectorTree`: `SelectorTree` for `DOMTree`, public and inlinable, with host `states`.
- `InteractionState` (hovered, active, and focused elements, `isFocusVisible`, and the target) and its `elementStates(in:)`, the `states` to style with.
  `RuleSet.usesState(_:)`: whether any rule depends on a state, so an embedder can skip restyling when none does.
- `ComputedValueSerialization`: computed values as CSS text, per property, and the properties that differ from their initial values.
  `resolvedValue(of:in:)` is a longhand's value as `getComputedStyle()` gives it: `currentcolor` as the used color and a `line-height` number as its used length.
  `value(ofFlowRelative:in:)` resolves a flow-relative longhand through the physical one it maps to under the style's writing mode and direction, and a flow-relative pair shorthand (`margin-block`, `border-inline-color`) from its two longhands.
  A color is `rgb()` when it was written in a legacy syntax and `color(srgb …)` otherwise (`AbsoluteColor.isLegacy`); a color of a space beyond sRGB (`lab()`, `color(display-p3 …)`) is gamut mapped while parsing and written as `rgb()`.
- `MathFunctionSerialization.specifiedValue(of:)`: a math function as a specified value, its calculation tree simplified (absolute lengths in pixels, what one unit can compute computed, a sum's terms of one unit added and sorted) and serialized as CSS Values 4, sections 10.10.1 and 10.13, say; nil when it is not a valid math function.
- `TransformListSerialization.specifiedValue(of:)`: a `transform` value as a specified value, each 2D function by its canonical name with its arguments separated by `", "`, math functions written by `MathFunctionSerialization`; nil when it is not a valid `transform`.
  The computed value is one `matrix()`, as `getComputedStyle()` resolves it; a translation's percentage is resolved against a box of no size, since only layout knows the reference box.
- `FontSpecifiedSerialization.longhandValues(of:value:)`: the specified values of `font` and the font longhands, each longhand's as CSSOM writes it, written from the component values (keywords kept, math functions simplified), with the longhands `font` leaves out as `normal`; `SpecifiedValueSerialization.shorthandValue(of:longhands:)` writes `font` back from them.
- `ComponentSpecifiedSerialization.longhandValues(of:value:)`: the specified values a declaration sets, written from its component values once `DeclarationParser` accepts them: the font properties by `FontSpecifiedSerialization`, shadows, counters, background positions, sizes, and repeats, and the alignment properties and `place-*` each by a serializer of their own, `border` and its sides as width, style, and color, `list-style` as its position and type, and a longhand of one component or each side of a shorthand of sides or of two values component by component (a named color as its keyword, another color by `ColorSerialization`, a math function simplified); nil for what it cannot write.
- `ColorSerialization.serialization(of:)`: a `<color>` component value as CSS Color 4, section 15, serializes its declared value, in its own space before gamut mapping; nil when it is not a color or is known only when computed (`currentcolor`, `light-dark()`).
- `FontMetrics`: the font metrics font-relative units use, as multiples of the font size, and `FontMetrics.fallback`.

### `PageStyle`

A library of its own, so that the `Style` library does not depend on ScriptEngineInterface: `PageStyleDeclarations()`, ScriptEngineInterface's `StyleDeclarationParsing` (`element.style` and `CSS.supports()`) answered by `DeclarationParser`, for any package's page tests and the app's page.
`PageSelectors()` is its `SelectorParsing` (`querySelector()`, `matches()`, `closest()`), over Selectors and `DOMSelectorTree`.
`PageComputedStyle(environment:policy:textMeasurer:)` is its `ComputedStyleReading` (`getComputedStyle()`): it keeps the last document it styled until the tree, `environment`, `policy`, or `stylesheets` (those loaded for the page) changes.

### `print-styles`

The command-line tool of milestone E-3: an HTML file in, every element with its computed style out.
`script/run page.html` prints the readable form (`StyledDocument.dump(dom:)`: each element with the properties that are not at their initial values, then its children indented, text in quotes); `--json` prints `StyleOutput`'s JSON of the whole styled tree, which `render-page --styled-tree` reads; `--width` and `--height` set the viewport (800 by 600), and `--user-stylesheet FILE` adds user stylesheets.
The executable is a thin shell around the `StyleTool` library (`StyleToolOptions`, `StylePrinter`), which parses with `DocumentParser`; the `Style` library itself does not depend on `DocumentParser`.

### What Layout and Paint get

Everything `StyleOutput`'s "What computed means here" promises: lengths in pixels with percentages kept, `line-height` numbers kept, `color` never `currentcolor` (border and background colors may be), border widths 0 under `none` and `hidden` and snapped otherwise, `display` blockified for the root, floats, absolutely positioned boxes, and flex and grid items, physical longhands only.
`::marker`, `::before`, and `::after` are element nodes with their text as a child text node, counters already resolved into it.
A list item (`display` with `isListItem`) gets a `::marker` first child when its marker has content: `content` on `::marker`, else the marker string of `list-style-type` (`"1. "`, `"• "`, a string).
Layout places it by the item's `list-style-position` (see `StyleOutput`'s "What goes in the tree").

## Conformance

The tests are two targets: `StyleTests` holds the unit and fixture tests, and `StyleConformanceTests` the ratchets on web-platform-tests and css-parsing-tests, with everything only they need (ConformanceRunner, JavaScriptCoreEngine, WPTTestharness, WPTSubtests).
`swift test --filter StyleTests` is the fast loop; `script/test` runs both.

Declarations and stylesheets are covered by hand-written fixtures: `Tests/Fixtures/Declarations/` holds pairs of `<name>.css`, a declaration list, and `<name>.parsed`, what each declaration parses to; `Tests/Fixtures/Stylesheets/` holds stylesheets and what they read to.
`Tests/Fixtures/Documents/` holds HTML documents, parsed by `DocumentParser`, and `<name>.styled`, their dump; each element's `title` says what the specification expects, and `cascade.html` ports the examples of CSS Cascading and Inheritance 5, sections 6 and 7 (with `cascade.user.css` as a user stylesheet).
`Tests/Fixtures/Linked/` is a page with `link` elements and `@import`s and the stylesheets they load, read by a loader over the folder; `Tests/Fixtures/FontMetrics/` is styled with `FixedWidthTextMeasurer`.
`STYLE_RECORD_FIXTURES=1 script/test` records the `.parsed` or `.styled` file of a new fixture; check it against the specifications before committing it.

**web-platform-tests' CSS3 Selectors suite is run under a ratchet.** `script/bootstrap` fetches `css/selectors` and `css/css-cascade` at the commit the other packages use.
`CSS3SelectorsTests` reads every `css/selectors/old-tests/css3-modsel-*.xml` with Foundation's `XMLParser` into an XML `DOMTree`, styles it with the user-agent stylesheet and its `style` elements, and then:

- for a page with a script, runs it with `TestScriptEvaluator`, a reader of the few JavaScript forms these scripts use (`test(function() {...})`, counted `for` loops, `const`, `getElementById`, `getComputedStyle(...).backgroundColor` and other color properties, `assert_equals`, and `common.js`'s `assert_background_color`, `assert_not_background_color`, `assert_color`);
- for a reftest whose reference is a row of lime and unstyled paragraphs (`reference/lime-bg-paras-*.xht`, `reference/three-p-lime-background-except-middle.xht`), checks that the page's text-holding elements have those backgrounds in that order (`ReferenceBackgrounds`);
- leaves the other reftests, which need rendering, out.

The expected failures are listed per upstream file in `Tests/ExpectedFailures/wpt/css/selectors/old-tests/<file>.txt`, by case name.
A case that fails without being listed fails the test, and so does a listed case that passes; `CONFORMANCE_RATCHET=tighten script/test` drops cases that now pass.
`STYLE_WPT_VERBOSE=1` prints why each case fails, and the message of each failing subtest of a testharness page.
The remaining failures are `::first-line` and `::first-letter`, interaction (`:hover`, `:focus`, `:target` through `test_driver`), DOM mutation, and the CSSOM.

**The `:lang()` files of `css/selectors/i18n` run the same way.** `SelectorsLangTests` parses each `css3-selectors-lang-*.html` with `DocumentParser`, styles it, and runs its script with `TestScriptEvaluator`, which reads an element's `offsetWidth` from its computed style: 0 when it makes no box, its border-box width when `width`, padding, and borders are pixel lengths, and a failure when it would need layout.
`css3-selectors-lang-014.html` fails: it asserts with an array literal, which the reader does not parse.

**The other `css/selectors` pages that check matching through computed style run as a browser would.** `SelectorsPageTests` runs the files it lists through `WPTTestharness`: parsed by `DocumentParser`, their scripts run in JavaScriptCore with upstream's `testharness.js`, selectors from `Selectors` (`PageSelectors`), and `getComputedStyle()` from this package (`PageComputedStyle`, which styles the whole page again after each change).
Same ratchet.
Custom properties are read from `StyledDocument.customPropertyValue(_:of:)`, since `ComputedStyle` does not carry them.
The failures use `document.styleSheets` or `CSSStyleSheet`, which the bindings do not have; are XHTML, which the adapter parses as HTML; or need `:placeholder-shown` and the `:is()` pseudo-class combinations of `is-where-pseudo-classes.html`.

**The `css/selectors/invalidation` pages run the same way.** `InvalidationPageTests` runs each testharness file of the folder: its script changes the DOM and reads `getComputedStyle()`, and `PageComputedStyle` styles the whole page again after each change, so the files test which elements match after a change, not how little is restyled.
The folder's reftests are reported as not run yet; `has-complexity.html`, whose 50,000 elements under `:has()` rules were quadratic to match, runs since Selectors answers `:has()` once per anchor (#2060).
They add up with the other `css/selectors` rows (`WPTRow.selectorsInvalidation`), and `Selectors` leaves the folder out of its row.

**Pages of the other directories that check the cascade and computed values run the same way.** `ComputedStylePageTests` runs the `css-cascade`, `css-color`, `css-contain`, and `css-values` files it lists, and those of the `parsing` folders of `css-align`, `css-backgrounds`, `css-borders`, `css-box`, `css-color-adjust`, `css-content`, `css-display`, `css-flexbox`, `css-fonts`, `css-images`, `css-inline`, `css-lists`, `css-logical`, `css-overflow`, `css-page`, `css-position`, `css-size-adjust`, `css-sizing`, `css-tables`, `css-text`, `css-text-decor`, `css-ui`, `css-viewport/zoom`, `css-will-change`, `css-writing-modes`, and `filter-effects`, through `WPTTestharness`, each reported to its directory's row.
Their window is 800 by 600 (`PageWindowGeometry`, #3608), the size they are styled at, so a script reading `innerWidth` or the root's `clientWidth` sees the viewport `vw` and `vh` are computed against.
The rest of `css-color-adjust` is `WPTModulesNotRunYetTests`' record of the directory, which leaves its `parsing` folder out.
A file is listed when its page runs and its passes test something `Style` does; a file whose subtests would pass only because a feature is missing (a custom property or an unsupported function reading as empty, an invalid value rejected only because its function is unknown) waits for the feature.
So the files of properties Style does not have wait, and every such property is in the checked gap lists of the CSS property coverage check (see "Coverage"), each with its issue; the `.sub.` files of `css-lists` wait for wptserve's substitution (#1482).
`css-sizing` has one parsing file outside its `parsing` folder, `stretch/parsing.html`, which runs here too (`WPTRow.sizingStretchParsing`) and which Layout leaves out of its row.
The `flood-opacity-*.svg` files of `filter-effects` wait for `WPTTestharness` to run an SVG page (#3857), and the `css-page` files about `@page` rules for those.
The `-valid` files of the properties Style has run too, listed in `PropertyParsingPages+Valid.swift` apart from those of `css-flexbox` and `css-fonts`.
Their `element.style` and `CSS.supports()` are answered by `PageStyleDeclarations`, over `DeclarationParser`: a value that is one math function is written by `MathFunctionSerialization`, a `transform` by `TransformListSerialization`, and what it can write by `ComponentSpecifiedSerialization`; a longhand of one simple token, and the longhands of a shorthand `SpecifiedValueSerialization.writesShorthand(_:)` names, when written without functions, by `SpecifiedValueSerialization`; Style has no serializer of the other specified values (#2084), so any other declaration keeps the text it was written with, and a check of its specified value passes only where that text is already canonical.
`cssText` writes the grid longhands back as `grid` or, failing that, `grid-template` when they are all there and the shorthand writes them, as CSSOM's "serialize a CSS declaration block" does; other shorthands are written only when a declaration set them.

**web-platform-tests' cascade layer files that keep their cases as data are run too.** `CascadeLayerTests` reads the `testCases` array of `css/css-cascade/layer-basic.html`, `layer-important.html`, and `layer-vs-inline-style.html` (`ScriptObjectList`, a reader of arrays of string-valued objects), adds each case's stylesheet (and `style` attribute) to the page, and checks the color the file checks; same ratchet.
The other files of the folder are reftests, use the CSSOM, or need `@import`; `revert-layer-001`, `002`, `003`, `005`, and `006.html` are ported by hand into `Tests/Fixtures/Documents/wpt-revert-layer.html` (citing the commit), and the specification's examples into `cascade.html`.

**web-platform-tests' math function files are run through the cascade.** `MathFunctionTests` reads the `-computed` and `-invalid` files of `css/css-values` for `min()` to `sign()` (listed in the test) with `MathTestReader`: the top-level calls with literal arguments of `numeric-testcommon.js`, `parsing-testcommon.js`, and `computed-testcommon.js` helpers and of each file's wrappers around them (every call in the wrapper, with its parameter written into templates), after top-level `const` strings are inlined and `for (let name of [literals])` loops are expanded.
Each case is checked on the file's own page with its declaration as `#target`'s `style` attribute: a length as `margin-left` (percentages resolved against the nearest ancestor width in pixels, as layout would), a number or other dimension as `margin-left: calc((value) / 1unit * 1px)`, an integer as `z-index`; equal to six significant digits, as a browser serializes.
`testComputedValueGreaterOrLowerThan` passes when the value resolves to at least a million, or at most minus a million.
The `-serialize` files' `test_computed_serialization` and `test_used_serialization` calls are read too (`SerializationCallReader`), written out or through a wrapper by its parameter names, when the expected value is a plain number, percentage, or dimension and the property is one the page can carry; their specified checks need `element.style` and are not ported.
A `-serialize` file that passes some subtests run whole is in `ComputedStylePageTests` instead, which checks its specified values through `element.style` too; a file is in one list, never both.
A page's check of a property Style does not have proves nothing: `element.style` keeps it as a plain JavaScript property and `getComputedStyle()` reads it as undefined, so a check that compares the property with itself passes (`orphans` in `calc-complex-unresolved-serialize`, which stays in `MathFunctionTests`).
Invalid cases use the property itself when `Style` has it, or one with the same grammar.
The failures are percentages inside the trigonometric and exponential functions (see Decisions), a script that changes the container's font size between cases, and `-0` read as 0⁻ (see Decisions).
`script/bootstrap` also fetches `css/css-values`, `css/css-color`, and `css/support`.

**web-platform-tests' color parsing files are run through the cascade.** `ColorParsingTests` reads the `color-*`, `alpha-color-*`, `opacity-*`, and `relative-color-out-of-gamut.html` files of `css/css-color/parsing` with `ColorTestReader`, which runs the little JavaScript they use around their helpers (arrays of strings, `for ... of` loops, template literals, `test[0]`).
A computed case passes when the value and the expected value compute to the same sRGB color within 0.006 per component on the file's own page (an expected `lab(...)` is compared by what it maps to, since `StyleOutput` holds sRGB); a valid case when the declaration is kept; an invalid one when it is dropped.
`opacity` is checked by its computed value as `ComputedValueSerialization` writes it; its failures are the tentative `opacity: auto`.
The failures use container query units (`cqw`), which `Style` does not parse yet; use `color-mix()` in `hsl` or `hwb` with an almost achromatic color; or expect a color out of the sRGB gamut, which `StyleOutput` cannot hold.
`color-layers()` is not parsed, so its invalid cases pass and its valid ones, checked by a helper the reader does not know, are not ported.
`ColorSampleTests` checks CSS Color 4's own sample values (`Tests/Fixtures/Colors/spec-samples.txt`, each line citing its section) against the sRGB swatches the spec gives.

**The web-platform-tests ratchets report to the conformance report, one row per directory.** `WPTRow` lists the rows: `wpt css-cascade`, `wpt css-color`, `wpt css-contain`, and `wpt css-values` measure their whole directory, `wpt css-flexbox` is Style's share of that suite, `css/css-flexbox/parsing` (the rest is `Layout`'s row of the same name), `wpt css-align`, `wpt css-box`, `wpt css-display`, `wpt css-logical`, `wpt css-overflow`, `wpt css-position`, `wpt css-sizing`, and `wpt css-tables` are Style's shares of those, their `parsing` folders (the rest is `Layout`'s too), `wpt css-backgrounds` is Style's share of that suite, `css/css-backgrounds/parsing` (the rest is `RenderPage`'s row of the same name), `wpt css-inline` and `wpt css-lists` are Style's shares of those, their `parsing` folders (the rest is `Layout`'s), `wpt css-grid` is Style's share of that suite, `css/css-grid/parsing` (the rest waits for `Layout`'s row, #878), `wpt css-fonts` and `wpt css-text` likewise (the rest is `Typesetting`'s), `wpt css-ui`, `wpt css-will-change`, and `wpt filter-effects` likewise (the rest is `RenderPage`'s), `wpt css-size-adjust` likewise (the rest is `Typesetting`'s), `wpt css-page` and, for `zoom/parsing`, `wpt css-viewport` likewise (the rest is `Layout`'s), and `wpt css/selectors` is Style's share of that suite, `css/selectors/old-tests`, the `css3-selectors-lang-*` files of `css/selectors/i18n`, and the files `SelectorsPageTests` runs (three `WPTRow`s of one name, which add up).
`Selectors`' row of the same name leaves out `old-tests`, and the `:lang()` files once #1149 lands.
`script/bootstrap` also fetches `common` and `resources`, the scripts `WPTSubtests` runs to count subtests, so a clean checkout counts as the shared cache does.
`ConformanceRatchet.fetchedFolders` repeats the bootstrap's folder list, and `WPTSubtests` reads scripts only from those folders, so a helper another package fetches into the shared cache does not change Style's counts; keep the two lists the same.
Files that load scripts from folders not fetched (`web-animations`, `html/resources`, and others) count as a lower bound.
The ratchets run on ConformanceRunner, a row per file: the cases keep the port's names and are padded with skips up to the file's subtests as `WPTSubtests` counts them (`WPTPortedFile.padded`; a color file checks only the properties `Style` has, and the math files skip what `MathTestReader` cannot read).
`WPTNotRunYetTests` skips every subtest of every other test file of each directory; `CSS3SelectorsTests` reports the reftests it does not run itself.
The modules beside the cascade whose work is parsing, cascading, and computing values (`css-conditional`, `mediaqueries`, `css-nesting`, `css-properties-values-api`, `css-mixins`, `css-color-adjust`, `css-forced-color-adjust`, `css-color-hdr`, `css-style-attr`, `css-env`, and `css-namespaces`) are fetched whole and counted as not run yet (`WPTModulesNotRunYetTests`, #910), one row per directory, each one record by WPTSubtests' `WPTDirectoryCases`.
`css-variables` was one of them; it is a `WPTRow` now, whose testharness files `ComputedStylePageTests` runs (`VariablesPages`), all but the animation and transition files and those none of whose subtests pass yet, and whose other files are not run yet, file by file.
The `css3-modsel-*.xml` files with neither a reference nor a script are not tests to web-platform-tests' manifest, and are not counted.

**css-parsing-tests' color files are run from the pinned checkout.** `script/bootstrap` fetches css-parsing-tests at the commit `CSSParser` uses.
`ColorFileTests` reads the 13 `color_*.json` files with `ColorPairFile`, a `SuiteAdapter` of pairs of an input and `null` or its serialization, and compares `ColorSerialization`'s output with numbers equal to a millionth.
The ratchet is the same one, with lists in `Tests/ExpectedFailures/css-parsing-tests/`, and each file is reported to the conformance report as the row `css-parsing-tests color`.
`lab()`, `lch()`, `oklab()`, and `oklch()` with a lightness outside its range or a negative chroma, which the files keep and CSS Color 4 clamps at parsed-value time, are upstream errata in `Tests/UpstreamErrata/css-parsing-tests/`, each with the clamped serialization as its corrected expectation (see Decisions).
The failures are `color_functions_5.json`'s `light-dark()`, which is known only when computed (see Decisions).

**web-platform-tests' `contain` parsing files are run through the cascade.** `ContainParsingTests` reads the `test_computed_value`, `test_valid_value`, and `test_invalid_value` calls of `css/css-contain/parsing/contain-computed.html`, `-valid.html`, and `-invalid.html` with `MathScriptScanner`: a computed case passes when `ComputedValueSerialization` writes the expected value (`strict` and `content` for the kinds they stand for), a valid case when the declaration is kept, an invalid one when it is dropped.
All cases pass.
Style only computes `contain`; what size containment does to a box is Layout's.

## Coverage

`CSSPropertyCoverageTests` holds Style to every CSS property webref lists (#3439), on ConformanceRunner's `CoverageCheck`, with webref pinned in `script/bootstrap` at ConformanceRunner's commit.
A property `DeclarationParser` does not accept must be in `Tests/CoverageGaps/css-properties/<spec>.txt`, the file of the spec webref says defines it, with its issue or a support decision.
A property Style starts to parse fails the check until its line is removed, and a property a spec adds fails it until it is listed.

## Benchmark

`script/benchmark` runs `StyleBenchmark` in a release build; it is skipped unless `STYLE_BENCHMARK` is set, which the script does.
Pass an element count to change the page size: `script/benchmark 100000`.
It styles a generated, page-shaped document (sections of articles with headings, paragraphs of links, spans, and emphasis, and lists, with classes from a fixed pseudo-random sequence) against the user-agent stylesheet and `Tests/Fixtures/Benchmark/page.css` (534 selectors once expanded, many with descendant combinators), best of five runs, parsing excluded.

Apple Silicon laptop, Swift 6.4.2, release build, 17,276 elements (37,175 styled nodes with text), measured while another agent's benchmark kept one core busy:

| Version | Time (ms) | ns per element |
|---|---:|---:|
| bucketed, no ancestor filter, no style cache | 235.7 | 13,641 |
| bucketed, no ancestor filter | 202.7 | 11,736 |
| bucketed, with the ancestor Bloom filter | 132.1 | 7,644 |

Later, with list markers generated (41,415 styled nodes: each `li` has a `::marker`), measured back to back while other agents' builds kept the machine at a load average near 20, so the two rows compare with each other and not with the ones above:

| Version | Time (ms) | ns per element |
|---|---:|---:|
| counters and markers | 168.4 | 9,745 |
| class lists split on bytes, a cache key's parent hashed once per run of siblings | 137.7 | 7,973 |

With matching cut short (every element taking its parent's style), the same page took 135.8 ms before the filter: matching was most of the time, and most of matching was selectors like `.c3 li a` walking up from every `a`.
Re-run before changing anything on the matching or cascade path.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
