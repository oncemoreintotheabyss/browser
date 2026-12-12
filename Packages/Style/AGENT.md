# Style

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The style stage of the rendering pipeline, between the DOM and Layout: parsing declarations into typed values, reading stylesheets, matching their rules against a `DOMTree`, the cascade of [CSS Cascading and Inheritance 5](https://drafts.csswg.org/css-cascade-5/), inheritance, computed values, and building the `StyledTree` of `StyleOutput` that Layout consumes.

Not here: tokenizing and parsing CSS syntax (`CSSParser`), selectors (`Selectors`), used values and anything that needs layout (`Layout`), resolving URLs and fetching stylesheets (the caller's `StylesheetLoading`).

## Contract

Consumed: `CSSParser` (rules, declarations, component values), `Selectors` (selector lists, matching, specificity, bucket keys), `DOM` (`DOMTree`, `NodeID`), `StyleOutput` (`ComputedStyle`, `StyledTree`), and `Typesetting` (`TextMeasuring`, `FontRequest`, `FontMetrics`, `Paragraph`, for font metrics).

Exposed:

- `DeclarationParser.parse(_:)`: a `CSSDeclaration` to the longhands it sets (`PropertyDeclaration`: a `PropertyID` and a `DeclaredValue`), empty when the declaration is invalid.
- `PropertyID`, `LogicalProperty`, `LogicalSide`, `SpecifiedValue`, `SpecifiedLength`, `LengthUnit`, `GeneratedContent`, `CSSWideKeyword`, `UnparsedValue`: the specified values, as plain data.
- `CalculationNode`: a math function's calculation tree, as plain data, for the parts of a `SpecifiedLength` (`calculations`) that are resolved when computed.

- `Stylesheet(parsing:origin:)`: a stylesheet's style rules flattened in order (`StylesheetItem`: `StyleRule` or a `@layer` statement), each `StyleRule` with resolved `SelectorList`, `CascadeDeclaration`s, `LayerName`, and `@media` conditions; `imports` (`ImportRule`, with its `position` among the items) when not loaded. `Stylesheet.declarations(ofStyleAttribute:)`.
- `StylesheetLoading` (the loader protocol callers implement: `loadStylesheet(url:baseURL:) async -> FetchedStylesheet?`), `FetchedStylesheet`, `Stylesheet.load(parsing:origin:url:loader:) async` (a stylesheet with its `@import`s loaded in place), `DocumentStylesheets.authorStylesheets(in:document:loader:) async` (`style` and `link rel=stylesheet` in tree order), and `StyleResolver.styleDocument(_:document:environment:stylesheets:textMeasurer:loader:) async`.
- `MediaQueryList`, `MediaQuery`, `MediaCondition`, `MediaFeatureTest`, `MediaEnvironment`: media queries and what they are evaluated against. `MediaEnvironment.preferredColorScheme` (`ColorScheme`, `.light` by default) is the user's preferred color scheme. `ColorSchemeValue`: a computed `color-scheme`.
- `CascadeOrigin`: user agent, user, author.
- `StyleResolver(stylesheets:environment:textMeasurer:)`: the rules of a list of stylesheets, as a `RuleSet`; `style(_:document:states:)` styles a `DOMTree` document into a `StyledDocument`. `StyleResolver.styleDocument(_:document:environment:stylesheets:textMeasurer:)` does it all with the user-agent stylesheet and the document's `style` elements. `textMeasurer` (any `Typesetting.TextMeasuring`, default nil) gives the font-relative units real metrics: pass `TextMeasurer()` in the browser, `FixedWidthTextMeasurer()` in tests.
- `StyledDocument`: the `StyledTree`, `node(for:)` from a styled node back to its DOM `NodeID` (`StyledNodeOrigin.node` is an index into `nodes`), `styledNode(for:)`, `style(of:)`, `colorScheme` (the root's used color scheme), `canvasColor` (`Canvas` in that scheme, for Paint), and `dump(dom:)`, the readable form. `imageElements(in:)` lists the HTML `img` elements, and `markImages(in:content:)` makes them replaced elements showing what the caller loaded (`StyleOutput.ReplacedContent`); an `img`'s `width` and `height` attributes are already in its style as presentational hints. Styling makes every HTML `canvas` replaced by itself: nothing to draw, and its `width` and `height` attributes (300 by 150 by default) as its natural size.
- `Stylesheet.userAgentHTML`, `DocumentStylesheets.authorStylesheets(in:document:)`.
- `DOMSelectorTree`: `SelectorTree` for `DOMTree`, public and inlinable, with host `states`.
- `InteractionState` (hovered, active, and focused elements, `isFocusVisible`, and the target) and its `elementStates(in:)`, the `states` to style with. `RuleSet.usesState(_:)`: whether any rule depends on a state, so an embedder can skip restyling when none does.
- `ComputedValueSerialization`: computed values as CSS text, per property, and the properties that differ from their initial values.
- `ColorSerialization.serialization(of:)`: a `<color>` component value as CSS Color 4, section 15, serializes its declared value, in its own space before gamut mapping; nil when it is not a color or is known only when computed (`currentcolor`, `light-dark()`).
- `FontMetrics`: the font metrics font-relative units use, as multiples of the font size, and `FontMetrics.fallback`.

### `print-styles`

The command-line tool of milestone E-3: an HTML file in, every element with its computed style out. `script/run page.html` prints the readable form (`StyledDocument.dump(dom:)`: each element with the properties that are not at their initial values, then its children indented, text in quotes); `--json` prints `StyleOutput`'s JSON of the whole styled tree, which `render-page --styled-tree` reads; `--width` and `--height` set the viewport (800 by 600), and `--user-stylesheet FILE` adds user stylesheets. The executable is a thin shell around the `StyleTool` library (`StyleToolOptions`, `StylePrinter`), which parses with `DocumentParser`; the `Style` library itself does not depend on `DocumentParser`.

### What Layout and Paint get

Everything `StyleOutput`'s "What computed means here" promises: lengths in pixels with percentages kept, `line-height` numbers kept, `color` never `currentcolor` (border and background colors may be), border widths 0 under `none` and `hidden` and snapped otherwise, `display` blockified for the root, floats, absolutely positioned boxes, and flex and grid items, physical longhands only. `::marker`, `::before`, and `::after` are element nodes with their text as a child text node, counters already resolved into it. A list item (`display` with `isListItem`) gets a `::marker` first child when its marker has content: `content` on `::marker`, else the marker string of `list-style-type` (`"1. "`, `"• "`, a string). Layout places it by the item's `list-style-position` (see `StyleOutput`'s "What goes in the tree").

## Conformance

Declarations and stylesheets are covered by hand-written fixtures: `Tests/Fixtures/Declarations/` holds pairs of `<name>.css`, a declaration list, and `<name>.parsed`, what each declaration parses to; `Tests/Fixtures/Stylesheets/` holds stylesheets and what they read to. `Tests/Fixtures/Documents/` holds HTML documents, parsed by `DocumentParser`, and `<name>.styled`, their dump; each element's `title` says what the specification expects, and `cascade.html` ports the examples of CSS Cascading and Inheritance 5, sections 6 and 7 (with `cascade.user.css` as a user stylesheet). `Tests/Fixtures/Linked/` is a page with `link` elements and `@import`s and the stylesheets they load, read by a loader over the folder; `Tests/Fixtures/FontMetrics/` is styled with `FixedWidthTextMeasurer`. `STYLE_RECORD_FIXTURES=1 script/test` records the `.parsed` or `.styled` file of a new fixture; check it against the specifications before committing it.

**web-platform-tests' CSS3 Selectors suite is run under a ratchet.** `script/bootstrap` fetches `css/selectors` and `css/css-cascade` at the commit the other packages use. `CSS3SelectorsTests` reads every `css/selectors/old-tests/css3-modsel-*.xml` with Foundation's `XMLParser` into an XML `DOMTree`, styles it with the user-agent stylesheet and its `style` elements, and then:

- for a page with a script, runs it with `TestScriptEvaluator`, a reader of the few JavaScript forms these scripts use (`test(function() {...})`, counted `for` loops, `const`, `getElementById`, `getComputedStyle(...).backgroundColor` and other color properties, `assert_equals`, and `common.js`'s `assert_background_color`, `assert_not_background_color`, `assert_color`);
- for a reftest whose reference is a row of lime and unstyled paragraphs (`reference/lime-bg-paras-*.xht`, `reference/three-p-lime-background-except-middle.xht`), checks that the page's text-holding elements have those backgrounds in that order (`ReferenceBackgrounds`);
- leaves the other reftests, which need rendering, out.

The expected failures are listed per upstream file in `Tests/ExpectedFailures/wpt/css/selectors/old-tests/<file>.txt`, by case name. A case that fails without being listed fails the test, and so does a listed case that passes; `STYLE_TIGHTEN_RATCHET=1 script/test` drops cases that now pass. `STYLE_WPT_VERBOSE=1` prints why each case fails. The remaining failures are `::first-line` and `::first-letter`, interaction (`:hover`, `:focus`, `:target` through `test_driver`), DOM mutation, and the CSSOM.

**The `:lang()` files of `css/selectors/i18n` run the same way.** `SelectorsLangTests` parses each `css3-selectors-lang-*.html` with `DocumentParser`, styles it, and runs its script with `TestScriptEvaluator`, which reads an element's `offsetWidth` from its computed style: 0 when it makes no box, its border-box width when `width`, padding, and borders are pixel lengths, and a failure when it would need layout. 41 of 42 cases pass; `css3-selectors-lang-014.html` asserts with an array literal, which the reader does not parse.

**web-platform-tests' cascade layer files that keep their cases as data are run too.** `CascadeLayerTests` reads the `testCases` array of `css/css-cascade/layer-basic.html`, `layer-important.html`, and `layer-vs-inline-style.html` (`ScriptObjectList`, a reader of arrays of string-valued objects), adds each case's stylesheet (and `style` attribute) to the page, and checks the color the file checks; same ratchet. All 47 cases pass. The other files of the folder are reftests, use the CSSOM, or need `@import`; `revert-layer-001`, `002`, `003`, `005`, and `006.html` are ported by hand into `Tests/Fixtures/Documents/wpt-revert-layer.html` (citing the commit), and the specification's examples into `cascade.html`.

**web-platform-tests' math function files are run through the cascade.** `MathFunctionTests` reads the `-computed` and `-invalid` files of `css/css-values` for `min()` to `sign()` (listed in the test) with `MathTestReader`: the top-level calls with literal arguments of `numeric-testcommon.js` and `parsing-testcommon.js` helpers and of each file's one-line wrappers around them. Each case is checked on the file's own page with its declaration as `#target`'s `style` attribute: a length as `margin-left` (percentages resolved against the nearest ancestor width in pixels, as layout would), a number or other dimension as `margin-left: calc((value) / 1unit * 1px)`, an integer as `z-index`; equal to six significant digits, as a browser serializes. Invalid cases use the property itself when `Style` has it, or one with the same grammar. 1271 of 1303 cases pass. The failures are percentages inside the trigonometric and exponential functions (see Decisions), `sibling-index()`, a script that changes the container's font size between cases, and `-0` read as 0⁻ (see Decisions). `script/bootstrap` also fetches `css/css-values`, `css/css-color`, and `css/support`.

**web-platform-tests' color parsing files are run through the cascade.** `ColorParsingTests` reads the `color-computed-*`, `color-valid-*`, and `color-invalid-*` files of `css/css-color/parsing` with `ColorTestReader`, which runs the little JavaScript they use around their helpers (arrays of strings, `for ... of` loops, template literals, `test[0]`). A computed case passes when the value and the expected value compute to the same sRGB color within 0.006 per component on the file's own page (an expected `lab(...)` is compared by what it maps to, since `StyleOutput` holds sRGB); a valid case when the declaration is kept; an invalid one when it is dropped. 11038 of 11055 cases pass; the rest use container query units (`cqw`) and `sibling-index()`. `ColorSampleTests` checks CSS Color 4's own sample values (`Tests/Fixtures/Colors/spec-samples.txt`, each line citing its section) against the sRGB swatches the spec gives.

**The web-platform-tests ratchets report to the conformance report, one row per directory.** `WPTRow` lists the rows: `wpt css-cascade`, `wpt css-color`, and `wpt css-values` measure their whole directory, and `wpt css/selectors` is Style's share of that suite, `css/selectors/old-tests`, which `Selectors`' row of the same name leaves out. Each ratchet writes a result per file it runs, with the file's subtests as counted by `WPTSubtests` as its upstream total when there are more of them than cases run (a color file checks only the properties `Style` has, and the math files skip what `MathTestReader` cannot read). `WPTNotRunYetTests` reports every other test file of each directory as not run yet, its subtests counted the same way; `CSS3SelectorsTests` reports the reftests it does not run itself. The `css3-modsel-*.xml` files with neither a reference nor a script are not tests to web-platform-tests' manifest, and are not counted.

**css-parsing-tests' color files are run from the pinned checkout.** `script/bootstrap` fetches css-parsing-tests at the commit `CSSParser` uses. `ColorFileTests` reads the 13 `color_*.json` files, pairs of an input and `null` or its serialization, and compares `ColorSerialization`'s output with numbers equal to a millionth. The ratchet is the same one, with lists in `Tests/ExpectedFailures/css-parsing-tests/`, and each file is reported to the conformance report as the row `css-parsing-tests color`. The failures are `lab()`, `lch()`, `oklab()`, and `oklch()` with a lightness outside its range or a negative chroma, which the files keep and CSS Color 4 clamps at parsed-value time (see Decisions), and `color_functions_5.json`'s `device-cmyk()`, custom color profiles (`color(--name ...)`), and `light-dark()`, which is known only when computed.

**web-platform-tests' `contain` parsing files are run through the cascade.** `ContainParsingTests` reads the `test_computed_value`, `test_valid_value`, and `test_invalid_value` calls of `css/css-contain/parsing/contain-computed.html`, `-valid.html`, and `-invalid.html` with `MathScriptScanner`: a computed case passes when `ComputedValueSerialization` writes the expected value (`strict` and `content` for the kinds they stand for), a valid case when the declaration is kept, an invalid one when it is dropped. All cases pass. Style only computes `contain`; what size containment does to a box is Layout's.

## Benchmark

`script/benchmark` runs `StyleBenchmark` in a release build; it is skipped unless `STYLE_BENCHMARK` is set, which the script does. Pass an element count to change the page size: `script/benchmark 100000`. It styles a generated, page-shaped document (sections of articles with headings, paragraphs of links, spans, and emphasis, and lists, with classes from a fixed pseudo-random sequence) against the user-agent stylesheet and `Tests/Fixtures/Benchmark/page.css` (534 selectors once expanded, many with descendant combinators), best of five runs, parsing excluded.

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

With matching cut short (every element taking its parent's style), the same page took 135.8 ms before the filter: matching was most of the time, and most of matching was selectors like `.c3 li a` walking up from every `a`. Re-run before changing anything on the matching or cascade path.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### `TestScriptEvaluator` learns host properties, not JavaScript

Issue 1002 lists 58 `css/selectors` files that check matching through computed style. Only the `:lang()` files use forms the reader already parses; the rest need arrow functions, `let`, wrapper functions, named-element globals, `querySelector`, or `getPropertyValue`. The reader gained `offsetWidth` and nothing else. Rejected for now: copying `Selectors`' test-only `PageScriptInterpreter`, or growing this reader into one, until the project owner decides whether tests may carry a JavaScript interpreter.

### css-parsing-tests' colors are their own row, and their unclamped Lab lightness is not followed

The `color_*.json` files test CSS Color's grammar, not CSS Syntax, so they are run here and reported as `css-parsing-tests color`, not added to `CSSParser`'s `css-parsing-tests` row, which leaves them out. The files expect `lab(110 0 0)` and `lch(10 -112.5 0)` to be kept as written; CSS Color 4, sections 9.2 and 9.3, clamp lightness to its range and chroma to zero or more at parsed-value time, which `ColorFunction` does. Those cases stay expected failures. Rejected: dropping the clamp to pass them, which would change how such colors render. A hue is normalized to [0, 360) when serialized (section 4.3), as the files expect.

### A document's stylesheets load at once

`DocumentStylesheets.authorStylesheets(in:document:loader:policy:)` reads the document's `style` and `link` elements into `PendingStylesheet`s first, then loads them all in one task group and puts them back in tree order before applying `media`, so a page waits for its slowest stylesheet rather than the sum (issue 465). The `@import`s inside one stylesheet load at once too, each taking its rule's place however they finish (issue 707). Rejected: handing the loader the whole list up front; a task group needs no change to `StylesheetLoading`.

### Background layers are lists, and image URLs remember their stylesheet

`background-image`, `-position`, `-size`, `-repeat`, `-origin`, and `-clip` parse to `SpecifiedValue.backgroundLayers`, one `BackgroundLayerValue` per comma-separated layer, and compute to `StyleOutput`'s lists, layer for layer; the `background` shorthand now sets all of them, not only the color. A position computes to a length-percentage from the near edge (`right 10px` is `calc(100% - 10px)`), so Paint never sees keywords. A `url()` keeps the text as written; a stylesheet read with a URL (`Stylesheet.load(parsing:origin:url:loader:)`, linked and imported) marks its images relative to that URL (`relativeImages(to:)`) right after parsing, so the cascade carries the base with the value and nothing per declaration has to remember where it came from. Images in `style` elements and attributes keep a nil base: the document's. Rejected: resolving to absolute URLs here (Style knows no document URL and has no URL parser). Gradients (`GradientGrammar`, CSS Images 3 and 4: linear, radial, conic, and their repeating forms) parse to a `SpecifiedGradient` and compute to `StyleOutput.ImageGradient`: lengths to pixels, percentages kept, positions as offsets from the near edges, a stop with two positions as two stops, `to left` and the other single sides as angles; interpolation hints are dropped and interpolation color spaces (`in oklab`) do not match. Not yet: `image()`, `image-set()`, and `cross-fade()` match and draw nothing (`none`); `background-attachment` is matched by the shorthand and dropped; a `url()` that reaches a property through `var()` resolves against the document.

### Colors that depend on the color scheme are resolved per element

`color-scheme` is Style's own inherited property (`PropertyID.colorScheme`, `ColorSchemeValue`), like the counter properties: `StyleOutput` does not carry it. An element's used color scheme is CSS Color Adjust 1, section 2.1's: the user's preference (`MediaEnvironment.preferredColorScheme`, which the engine takes from the system's appearance) when the element supports it, else the first of `light` and `dark` it names, else light; `normal` supports the page's supported color schemes, the first HTML `meta name=color-scheme` whose `content` parses as `color-scheme` (HTML, section 4.2.5.4). `light-dark()` and the system colors need that scheme, so like `currentcolor` inside a color function they fail while a stylesheet is read and the declaration is parsed again when computed (`ColorParser.colorScheme`, a task-local), after `color-scheme`. `color`'s initial value is `CanvasText` in the used scheme, which the root takes when nothing sets its color. `StyledDocument.colorScheme` is the root's used scheme and `canvasColor` its `Canvas`, for Paint's `canvasColor`. A dark scheme's system colors are Chromium's (`Canvas` #121212, `CanvasText` white, `LinkText` #9e9eff, `VisitedText` #d0adf0, and so on), with `Mark`, `MarkText`, and `GrayText` as in light. Known limit: a system color is resolved where it is declared and inherited as a color, so a child with another scheme keeps its parent's `CanvasText`; browsers keep the keyword until used, which needs `StyleOutput` to carry system colors. Rejected: a `StyleOutput` property for the scheme and a dark canvas in Paint (Paint already takes the canvas color, and nothing else downstream needs the scheme); resolving system colors once per document from the root's scheme (wrong inside an element with its own `color-scheme`, which is what sites use to theme parts of a page).

### `img` elements are marked replaced after styling, by the caller's images

Which elements are replaced is HTML's rendering section, so it is here; whether an image has loaded and how big it is is the caller's, who fetches and decodes. So styling stays as it was, and `StyledDocument.markImages(in:content:)` afterwards sets `StyleOutput.ReplacedContent` on every HTML `img`, with what the caller hands back for each element (`imageElements(in:)` lists them, so it can load them first). A new image arriving means marking again on a fresh copy of the styled document, not styling again. Rejected: a loader protocol passed into `styleDocument` (as stylesheets are), which would make styling wait for images or make the tree depend on timing. The `width` and `height` attributes are presentational hints like `li value` (`ImageDimensions`), parsed by HTML's rules for dimension values; the `aspect-ratio` hint waits for `aspect-ratio` in the computed style. Not yet: `alt` text in place of a broken image, `<input type=image>`, `<object>`, and `<video>`. A `canvas` needs nothing from the caller, so styling marks it (`markCanvases`), always as embedded content: HTML makes it show its fallback content when scripting is disabled, and there is no script engine here yet, but pages are written for browsers that script (and the `scripting` media feature still answers `none`). Its `width` and `height` attributes are not dimension hints; the `aspect-ratio` hint they also map to waits as `img`'s does.

### Shadows compute to pixels with every part filled in

`box-shadow` and `text-shadow` parse to `SpecifiedValue.shadows` and compute to `StyleOutput.Shadow` lists with lengths in pixels, a missing blur or spread as 0, and a missing color as `currentcolor` (resolved by Paint, against the element whose shadow it is; `text-shadow` inherits, and CSS Text Decoration resolves its `currentcolor` against the element whose text casts it).

### Corner radii keep their percentages

`border-radius` and its four corners compute to `StyleOutput.CornerRadius`, a pair of length-percentages: percentages of the border box's width and height are Paint's to resolve, and so is scaling overlapping radii down (CSS Backgrounds 3, section 5.5). An elliptical corner is a new `SpecifiedValue` case, `lengthPair`. Not yet: the flow-relative corners (`border-start-start-radius` and the rest), which need new `LogicalProperty` cases mapped by writing mode.

### Text decorations are computed per element; Paint propagates them

`text-decoration-line`, `-style`, `-color`, `-thickness`, `text-underline-offset`, and the `text-decoration` shorthand (its four longhands; `text-underline-offset` is not one of them) are computed as each element declares them, with the thickness's and offset's percentages resolved against the element's font size, as CSS Text Decoration 4 computes them. Which text a decoration is drawn under is Paint's, since it follows boxes. The line keywords get their own `SpecifiedValue` case, `textDecorationLine`, as `list-style-type` did. The user agent sheet has HTML's rules: links, `u`, and `ins` underlined, `s`, `strike`, and `del` struck through, `abbr[title]` with a dotted underline. Not yet: `text-underline-position`, `text-decoration-skip-ink`, and `text-emphasis`.

### Class lists are split on bytes, and a cache key hashes its parent once

The `class` attribute was split twice per element (rule buckets and the ancestor filter) into `Character`-split, Unicode-lowercased strings. Now it is split on its UTF-8 bytes at ASCII white space; bucket keys are ASCII-lowercased (`asciiLowercased()` returns the string itself when it has no uppercase ASCII), on both the rule and the element side, so a class or ID with non-ASCII uppercase letters goes in a bucket by its own spelling and the matcher still decides; the ancestor filter hashes each class straight from the bytes. The style cache's key used to hash the whole parent `ComputedElement` for every child; `CacheKey` now carries the parent's hash, computed once and remembered while the next element has the same parent (comparing a parent with itself is a few pointer comparisons, since copies share their groups). Together about 18% faster on the benchmark page (see Benchmark). Rejected: interning parents by identity, which `ComputedElement` (a value) does not have.

### Stylesheets are loaded through an asynchronous protocol the caller implements

Style decides what to load and where it goes; the caller resolves URLs, fetches, and decodes, behind `StylesheetLoading.loadStylesheet(url:baseURL:) async -> FetchedStylesheet?`. Asynchronous, because fetching waits on the network and the engine's callers are asynchronous already; a synchronous protocol would make the loader block a thread per fetch. URLs stay strings: `baseURL` is the importing stylesheet's URL as the loader returned it, or nil for the document's base URL (a `link`, or an `@import` in a `style` element), so Style needs no URL package. An imported stylesheet's items take the place of its `@import` (CSS Cascading and Inheritance 5, section 2: "as if they were written in place of the @import rule"), with the import's media as a condition on each item and the import's layer around them, declared where the import stood; anonymous layers of an imported stylesheet are renumbered past the importer's. `supports()` is evaluated while reading, and a false one drops the import ("is not loaded"). A failed fetch, or an import of a stylesheet it is already inside (a cycle), is left out; chains stop at 16 imports. `link` elements count when HTML, `rel` has `stylesheet` and not `alternate`, `href` is not empty, `disabled` is absent, and `type` is absent or `text/css`; their `media` limits the stylesheet, and they take their place in tree order among `style` elements. The synchronous `styleDocument` and `authorStylesheets(in:document:)` are unchanged and load nothing. Fetches run one after another, in document order; parallel fetching, preloading, and render-blocking are the loader's and the engine's to add. Rejected: returning the list of URLs for the caller to fetch and pass back, which makes every caller rebuild the import tree and its cascade positions.

### Counters are resolved during the tree walk, in tree order

`counter-reset`, `counter-increment`, and `counter-set` are Style's own properties, like `content` (new `PropertyID` cases and a `SpecifiedValue.counterChanges` case, additive for the same reason as the `list-style` decision below). The tree walk keeps CSS Lists 3, section 4.4's CSS counters sets (`CounterScopes`): each element and generated pseudo-element inherits counters from its preceding sibling or parent and their values from the element before it in tree order, then applies reset, increment (with the implicit `list-item` increment of section 4.6), and set, unless it is `display: none` (section 4.5); `counter()` and `counters()` read the result, and instantiate a counter at 0 when there is none. Only the sets an unfinished parent or the next sibling still needs are kept. HTML's list attributes are presentational hints (`PresentationalHints`): `li value` as `counter-set: list-item value`, `ol start` and `reversed` as `counter-reset`, as section 15.3.7 of the HTML Standard says, in the user-agent origin after every user-agent rule; an element with one is not shared through the style cache. A reversed counter given no starting value gets section 4.4.2's value only for `list-item`, from the list's own `li` elements in the DOM (their `value` attributes included); computing it in general needs the styles of elements not yet styled, so other reversed counters start at 0. `::marker` rules are filed in the rule set now, and the user-agent stylesheet gives markers `white-space: pre`; other `::marker` property restrictions (section 3.1.1) are not applied.

Counter styles: `decimal`, `decimal-leading-zero`, the numeric scripts of CSS Counter Styles 3, section 6.1, `lower-roman` and `upper-roman` (1 to 3999), `lower-alpha`, `upper-alpha`, `lower-latin`, `upper-latin`, `lower-greek`, and the bullets `disc`, `circle`, `square`, `disclosure-open`, and `disclosure-closed`. The other predefined styles (CJK, Hebrew, Armenian, Georgian, kana, Ethiopic) and `@counter-style` rules, which are dropped, fall back to `decimal`, which is what a style that does not exist does. Rejected: a counters pass over the finished styled tree, which would have to write text into the tree after the fact.

### `list-style` without images, and a `SpecifiedValue` case for its type

`list-style-type` and `list-style-position` are `StyleOutput` properties now (added for markers, as that package's Decisions and contract say). `list-style-image` is not: `StyleOutput` has no images, so the shorthand matches `none` for it and makes a declaration with any other image invalid, as a browser without image markers would. A `<string>` type needs a specified value of its own, so `SpecifiedValue` has a `listStyleType` case. Adding a case to a public enum would break a switch over it in another package; none switches over `SpecifiedValue` (checked on main: `RenderPage` and `SwiftEngine` call only `StyleResolver.styleDocument`). Counter style names are matched in ASCII lowercase when predefined and kept as written otherwise (CSS Counter Styles 3, section 3).

### Font metrics come from `Typesetting`, so `Style` depends on it

`ex`, `cap`, `ch`, `ic`, their root forms, and `lh` under `line-height: normal` use the first available font's metrics (CSS Values 4, section 6.1.1) as `Typesetting` measures them: x-height and cap height from `TextMeasuring.metrics(of:)`, `ch` and `ic` as the max-content widths of "0" and "水", and `normal` as ascent plus descent plus line gap (what `Typesetting` and Layout use for it). `FontMetricsTable` measures each font once at 100 pixels and keeps its metrics as multiples of the size, behind a `Mutex`; an element's font is looked up once, after its font properties are computed. The dependency runs `Style` → `Typesetting` → `DisplayList`; nothing in `Typesetting` knows `Style`, and `Layout` depends on both without a cycle. `StyleResolver` takes any `TextMeasuring`, so tests pass `FixedWidthTextMeasurer` (the Ahem numbers: x-height and cap height 0.8em, every character 1em, `normal` 1em) and stay the same on every machine; without one, `FontMetrics.fallback` is used as before, so existing callers are unchanged. `print-styles` passes `TextMeasurer()`. Rejected: a protocol of `Style`'s own that the engine adapts to `Typesetting`, which is a second protocol for what `TextMeasuring` already says, and an adapter every caller would write. Known limits: `ic` measures "水" with font fallback, where the spec wants 1em when the first available font lacks the glyph; media queries' font-relative units still use the fallbacks (`MediaEnvironment` has no measurer).

### Every color is gamut mapped to sRGB while parsing

`StyleOutput.AbsoluteColor` and the display list are sRGB, so `lab()`, `lch()`, `oklab()`, `oklch()`, `color()` with every predefined space (`srgb`, `srgb-linear`, `display-p3`, `display-p3-linear`, `a98-rgb`, `prophoto-rgb`, `rec2020`, `xyz`, `xyz-d50`, `xyz-d65`), relative colors (`lab(from red l a b)`), `color-mix()`, and `light-dark()` are parsed into a `ColorValue` (a space, three components that may be missing, and alpha), then converted to sRGB with CSS Color 4's sample conversion code (section 19: the matrices, transfer functions, and Bradford adaptation, as published) and mapped into the sRGB gamut with section 14.2's binary search with local MINDE (chroma reduced in OkLCh, deltaEOK, a JND of 0.02). That is what a browser shows on an sRGB display; the spec's computed value keeps the color's own space, which only matters for serialization, interpolation of computed values (transitions), and a wide-gamut display, none of which exist here. Colors inside sRGB are unchanged, and `hsl()` and `hwb()` convert to sRGB directly so they stay exact. Rejected: clipping each channel to [0, 1], which shifts hue and lightness; carrying the color's space in `AbsoluteColor`, which is a contract change for a display that cannot show it. When `StyleOutput` gets a color space, `ColorValue` is the value to hand over.

`color-mix()` follows CSS Color 5, section 3, with CSS Values 5's "normalize mix percentages" (section 6.1, forced): one or more colors, interpolated pairwise in the given space (Oklab when none is given) as CSS Color 4, section 13, says: missing components carried forward to their analogous components, then taken from the other color, hues fixed up by `shorter`, `longer`, `increasing`, or `decreasing`, and components premultiplied by alpha. Relative colors convert the origin the same way, so a missing origin component stays `none`. A math function's percentage in `color-mix()` is clamped to [0%, 100%]; a literal one outside it is invalid.

`light-dark()` is the color for the element's used color scheme (see the color scheme decision).

### `currentcolor` and relative lengths inside functions are resolved when computed

A declaration that does not parse, but would with `currentcolor` and the relative units known (`color-mix(in srgb, currentcolor 20%, transparent)`, `rgb(from currentcolor r g b / 50%)`, `opacity: calc(1em / 20px)`), is checked by parsing it with a placeholder color and placeholder lengths; if that works it is kept as an `UnparsedValue`, as `var()` is, and parsed again when the element is computed, with `currentcolor` the element's `color` (the parent's in `color` itself) and the element's font and viewport for relative units (the parent's font in the font properties). The two are task-local values (`ColorParser.currentColor`, `CalculationEvaluator.relativeLengths`), read only on those paths. The computed value is then an absolute color, so a child that inherits it gets the color, not the expression: the spec keeps `currentcolor` in a computed `color-mix()`, which differs only for an inherited non-`color` property, and no inherited color property besides `color` exists yet. Rejected: a new `SpecifiedValue` case for color expressions, which adds a case to a public enum the engine wiring may switch over. A declaration invalid both ways is dropped at parse time as before; one that parses only with an element is "invalid at computed-value time" if it fails then.

### Math functions are typed calculation trees, linear parts folded into `SpecifiedLength`

Every math function of CSS Values 4, section 10 (`calc()`, `min()`, `max()`, `clamp()`, `round()`, `mod()`, `rem()`, the trigonometric and exponential functions, `abs()`, `sign()`, and the constants) parses into a `CalculationNode` tree typed with CSS Typed OM 1's type algebra (`CalculationType`: exponents per base type and a percent hint, "add two types", "multiply two types", "invert a type", "make a type consistent"), so `calc(1px * 2px / 1px)` is a length and `calc(.25 + 25%)` in `opacity` is invalid, as section 10.9 says. Percentages take the type of what they resolve against in the context (`<length>` in `margin-left`, themselves in `opacity`). A tree of a length type then becomes a `SpecifiedLength`: sums and products by numbers fold into its terms and percentage; any other part is evaluated now when it holds only absolute units, and otherwise kept in `SpecifiedLength.calculations` and evaluated with the element's font and viewport when computed. Angles are carried in degrees and the trigonometric functions get explicit factors of π/180, so the evaluator is plain arithmetic. NaN, infinities, and signed zeros follow section 10.9.2 inside a tree and are censored at the top: NaN and 0⁻ become 0, and an infinite length is clamped to 33,554,428 pixels (Chromium's largest layout unit; the spec leaves the limit to the UA), an infinite `<integer>` to the range of `Int32`.

A percentage inside a part that is not linear, such as `width: min(50%, 20px)` or `round(10%, 1px)`, can only be resolved at layout: the part is kept in `SpecifiedLength.calculations`, and when computed, `LengthContext.expression(of:)` turns the value into a `StyleOutput.LengthPercentage.expression` (every relative unit resolved, every part without a percentage evaluated), which Layout resolves with `resolved(against:)` wherever it resolves percentages. `font-size`, `line-height`, and `vertical-align`, whose percentages are resolved when computed, resolve the same expression against their own basis. A `<length>` that allows no percentage refuses one anywhere in a math function.

Not supported, each making its declaration invalid:

- A percentage under a function the expression cannot carry: the trigonometric and exponential functions, `sqrt()`, `pow()`, `log()`, and `atan2()` (`CalculationNode.canCarryPercentages`). They need Foundation, which `StyleOutput` does not use, and no real stylesheet puts a percentage there.
- `round(line-width, ...)`, which needs the device pixel ratio while parsing.

`-0` is read as 0⁺. Section 10.9.2 says "''0'', ''+0'' and ''-0'' all produce the standard "unsigned" zero", while five web-platform-tests cases (`pow(-0, -1)`, `calc(1 / sqrt(-0))`) expect 0⁻, as browsers do; the spec's text wins here, and the cases stay listed as failures. Rejected: keeping only `calc()` and adding `min()` and `max()` by hand, which repeats the type checking for each function.

### An ancestor Bloom filter, because it measured a third faster

Each filed selector keeps up to four hashes of the IDs, classes, and local names its compound selectors to the left of a child or descendant combinator require (`AncestorFilter.ancestorHashes`); the tree walk keeps a counting Bloom filter of its ancestors' hashes, pushing on entering an element and popping after its `::after`. A selector whose required hash is certainly absent is skipped before the matcher runs. On the benchmark page this took styling from 202.7 ms to 132.1 ms. Counters are 32-bit, so no document is deep enough to wrap one into a false "absent". Names are hashed in ASCII lowercase, so the filter stays a necessary condition in case-sensitive and case-insensitive documents alike. Rejected for now: nth-index caches and `:has()` filters, which nothing measured yet asks for.

### The CSS3 Selectors suite runs from the pinned checkout, scripts and all

The suite's files observe matching through computed colors, so they are the best end-to-end check of matching and cascade together. Their scripts use a handful of JavaScript forms, so a small reader of exactly those forms runs them as they are (the same trade `Selectors` made for its attribute-case files): the suite tracks upstream and gets a real ratchet. Rejected: porting each file's expectations by hand into fixtures, which goes stale, and waiting for a JavaScript engine. Reftests whose reference is a lime/unstyled row of paragraphs are checked from computed backgrounds, a style-level reading of "renders like the reference"; the other reftests wait for rendering.

### `:checked` comes from the content attributes too

`DOMSelectorTree` matches `:checked` for an HTML checkbox or radio `input` with `checked`, and an `option` with `selected`: their checkedness and selectedness before any user interaction. The suite's `:checked` file needs it; the embedder overrides with `states` once there is form state.

### The cascade sorts each element's declarations once and rolls back with exclusions

For an element, every matched declaration gets a `CascadePriority` (origin and importance, then element-attached styles and layer in one number, then specificity, then order) and they are sorted once, highest first. The first declaration of each property wins, unless it is `revert`, `revert-layer`, or `revert-rule`, which instead exclude what they roll back from the rest of the list for that property: the whole origin; the origin's declarations from the layer's normal level up ("as if no rules were specified in the current cascade layer— or between its normal and important levels"); the `style` attribute alone; or the rule. `revert` in the user-agent origin is `unset`. Rejected: a pass per origin and layer, which repeats the sort for the rare keyword.

### Flow-relative properties cascade after a first pass for `writing-mode` and `direction`

Only when an element has a flow-relative declaration: the cascade runs once for `writing-mode`, `direction`, and custom properties, computes them, then maps each flow-relative declaration to its physical property and runs again, so `margin-inline-start` and `margin-left` cascade together by priority.

### `var()` is substituted at computed-value time, then the declaration is parsed again

A declaration containing `var()` keeps its component values (`DeclaredValue.unparsed`, with the shorthand it came from and which longhand it is). Custom properties inherit as component values, are resolved with cycle detection (a cycle makes its members invalid, which is the guaranteed-invalid initial value), and a `var()` without a value falls back or makes the declaration invalid at computed-value time, which is `unset`. Substitution works on component values, not on re-tokenized text: `var(--a)px` stays two values where a browser would re-tokenize into one dimension.

### Computed styles share storage by writing only changes, and siblings share whole styles

`ComputedStyle(inheritingFrom:)` shares the parent's inherited groups and the initial non-inherited ones; every write goes through `update(_:to:)`, which writes only a different value, so a group is copied only when it really changes. On top, a cache keyed by the parent's computed values, the matched rules with their specificities, and the container's display gives elements without a `style` attribute the very same `ComputedElement` as an earlier element with the same inputs, so siblings that match the same rules share all their groups. Rejected: interning finished styles by hash, which costs a full hash per element and saves no computation.

### Origins are user agent, user, and author; there is no presentational hint origin

The HTML rules the standard gives "as presentational hints" (`pre[wrap]`, `center`, `div[align]`, `br[clear]`) are in the user-agent stylesheet. Their precedence differs slightly from a separate author-level hint origin (an author rule of any specificity beats them either way). Attribute mappings that need parsing rules (`bgcolor`, `width`, `<font size>`) are not implemented.

### The user-agent stylesheet is HTML's, with `h1` to `h6` for `:heading`

Written from section 15 of the HTML Standard, only with properties Style parses. The standard now writes the heading rules with `:heading(n)`, which `Selectors` does not support; `h1` to `h6` match the same elements when no `headingoffset` is used.

### Host state comes from `DOMSelectorTree.states`, plus links

`:link` and `:any-link` match HTML `a` and `area` with `href` (nothing is visited), `:defined` matches everything but autonomous custom elements, and every other state (hover, focus, checked, enabled) is whatever the embedder passes. `dir=auto` is treated as no `dir`.

The embedder describes interaction with an `InteractionState`, and Style spreads it as HTML says: `:hover` and `:active` on the element and every ancestor element (in the DOM tree; there is no shadow DOM, so it is the flat tree), `:focus-within` on the focused element and its ancestors, `:focus-visible` only when the embedder says the focus is visible (it knows whether the keyboard moved it), and `:target` on the target alone. The label of a hovered control is not hovered yet: there are no form controls. `RuleSet.usesState` is collected while selectors are filed, from every pseudo-class anywhere in them (`:is()`, `:not()`, `:where()`, `:has()`, `of S`, and after `::before`, `::after`, and `::marker`), so a page without `:hover` rules restyles for nothing when the pointer moves. Rejected: restyling only the elements whose matched rules change, which needs invalidation sets per state (Blink's approach); the whole document is styled again when a used state changes, which costs about 5 ms on a 137 KB page in a release build. Rejected too: walking the selectors in `Selectors`, which would be a contract addition to save Style one file.

### `larger` and `smaller` are a ratio of 1.2

CSS Fonts 4, section 2.5, allows "a simple ratio ... around 1.2–1.5" instead of stepping through the keyword table.

### Stylesheets are flattened when read; `@media` and layer order wait for the document

Nesting, `@supports`, and `@namespace` do not depend on the document, so reading a stylesheet resolves them: a `Stylesheet` is a flat list of style rules with `&` already replaced (`parseNestedSelectorList` then `replacingNestingSelector`, as `Selectors` asks), and a nested declarations rule takes its parent's selectors (CSS Nesting 1, section 5: it "matches the exact same elements and pseudo-elements as its parent style rule, with the same specificity behavior"). `@media` conditions and `@layer` statements are kept in order, because the layer order can depend on which media queries match (CSS Cascading and Inheritance 5, section 6.4.3). Rejected: keeping the rule tree, which every consumer would walk the same way.

### At-rules without a cascade effect here are dropped

`@font-face`, `@keyframes`, `@page`, `@property`, `@counter-style`, `@container`, `@scope`, `@starting-style`, and unknown at-rules are dropped with their contents. `@container` and `@scope` hold style rules, but applying them needs layout and scoping roots; dropping them is what a browser that does not support them does. `@import` and `<link rel=stylesheet>` are loaded through `StylesheetLoading` (see the loading decision).

### Media features have fixed answers but the viewport and the color scheme

`MediaEnvironment` carries the viewport size, resolution, and the preferred color scheme (`prefers-color-scheme`); every other feature answers for a color screen with a fine pointer that can hover, no other user preferences, and `scripting: none` (there is no script engine in the pipeline yet, so `<noscript>` content is shown, as HTML's UA stylesheet implies).

### The package is `Style`, and no type in it is named `Style`

Neither Foundation nor SwiftUI declares a type named `Style` (checked by compiling a reference to one against both), so `import Style` next to them is unambiguous. No type here takes the module's name either, for the reason `StyleOutput` gives: a type named like its module makes `Style.X` mean a member of the type.

### System colors are fixed colors per color scheme

Section 6.2 allows fixed values "which do not reflect customisation or theming choices made by the user". In a light scheme the values are the ones Chromium and WebKit use where they agree, in a dark one Chromium's; the deprecated keywords of Appendix A map to the system color it names. They were resolved at parse time while there was only a light scheme; now they wait for the element's used color scheme (see the color scheme decision).

### Shorthands set every longhand; the ones a value leaves out are `initial`

Every shorthand's definition says omitted longhands are reset to their initial values, and the CSS-wide keyword `initial` says exactly that, so a shorthand parses to one `DeclaredValue` per longhand, using `.cssWide(.initial)` for the omitted ones. No property needs its initial value spelled out a second time as a specified value.

### Values are kept unresolved until computed

`SpecifiedLength` is a sum of amounts per unit plus a percentage, so `2em`, `50%`, and `calc(100% - 2em)` are one type, and `em` resolves against the element the value ends up on. `calc()` is evaluated while parsing as far as it is linear (sums, and products and quotients by numbers); the other math functions are kept as calculation trees until computed (see the math functions decision).

### Logical properties are their own longhands until the element's writing mode is known

`margin-inline-start` and its kind are `PropertyID.logical`, mapped onto physical longhands once `writing-mode` and `direction` are computed for the element, as CSS Logical Properties 1, section 4, requires (they cascade with the physical ones in the same logical property group).

### Keywords outside `StyleOutput` are matched and then dropped or mapped

`font-variant` in `font`, `white-space-trim` in `white-space`, `text-wrap-style` in `text-wrap`, and every `background` part but the color are matched against their grammar, so an invalid shorthand is still dropped, and then discarded because `StyleOutput` has nowhere to put them. Generic font families `StyleOutput` has no case for (`math`, `ui-serif` and the other `ui-` families, `generic()`) are left out of the family list, which is what font matching would do with them anyway. `word-break: break-word` is `normal` (its effect on `overflow-wrap` cannot be expressed). `font-style: left` and `right`, `font-size: math`, `display: ruby` and `run-in`, and `content` images, counters, and `leader()` are not supported and make their declaration invalid.
