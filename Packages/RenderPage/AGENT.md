# RenderPage

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

`render-page`, the end-to-end command-line tool of milestone E-4: a page in, a PNG of its viewport out, running every stage of the rendering pipeline that exists. Also the `RenderPage` library the tool is a thin shell around, so the pipeline can be tested.

Not here: any stage's own logic. Each stage is its package's; this package only connects them, reads files, and writes the PNG.

## Contract

Exposed:

- The executable `render-page`. `script/run` builds and runs it, passing every argument through; paths are relative to where it is run from.
- `RenderOptions`: the arguments, read with `RenderOptions(arguments:)`, and `RenderOptions.usage`. `RenderError` for arguments it cannot read.
- `PagePipeline(viewport:scale:)`: `fragmentTree(for:)` (Layout with Typesetting's `TextMeasurer`), `displayList(for:styledTree:)` (Paint with the system's fonts), `bitmap(of:)` (Raster's `CoreGraphicsRasterizer`), and `png(of: RenderOptions.Input)`.

Consumed: `DocumentLayout` from Layout, `DocumentPainter` from Paint, `CoreGraphicsRasterizer` and `PNGEncoder` from Raster, `TextMeasurer` from Typesetting, and the JSON forms of `StyledTree`, `FragmentTree`, and `DisplayList`.

## Entry points

```sh
script/run --styled-tree page.json --output page.png [--width 800] [--height 600] [--scale 1]
script/run --styled-tree page.json --fragment-tree fragments.json --output page.png
script/run --display-list list.json --output list.png
```

| Starts from | Stages it runs |
|---|---|
| `--styled-tree` (StyleOutput's JSON) | layout, paint, raster |
| `--styled-tree` with `--fragment-tree` (Layout's JSON) | paint, raster |
| `--display-list` (DisplayList's JSON) | raster |

The viewport is the picture: `--width` by `--height` CSS pixels, drawn at `--scale` device pixels per CSS pixel. A fragment tree keeps the viewport it was laid out for; the picture is still the size the arguments give.

Missing: HTML in. `DocumentParser` (HTML into a `DOMTree`) is on main; Style (issue 182, the cascade from a `DOMTree` to a `StyledTree`) is not. When it lands, add `--html FILE` as the first row of the table: parse, style (with the user agent style sheet), then the styled tree path. The samples already have their HTML beside them for that.

## Samples

`Tests/Fixtures/samples/<name>.html` is a page; `<name>.json` is the styled tree a browser's cascade gives it, written by hand with the default style sheet's values (`body` margin 8, `h1` 32 pixels bold with margins of 21.44, `h2` 24 pixels with 19.92, `p` margins of 16, `code` 13 pixel monospace), inherited values spelled out; `<name>@<scale>x.png` is what the tool draws for it in a 400 by 300 viewport.

- `boxes`: a bordered card with a dashed and a centered double-bordered box inside, an `overflow: hidden` box clipping a taller child, a box at half opacity, and the body's background on the canvas.
- `headings-and-paragraphs`: two headings and two paragraphs, one wrapping; also at 2x.
- `mixed-inline-text`: italic, bold, a bordered and padded span that breaks across two lines, monospace code in another color and size, and a centered blue paragraph.

`SampleTests` draws each and compares it with its PNG with Raster's tolerances: 8 per channel and 0.1% of pixels for `boxes`, 48 per channel and 1% of pixels for pages with text. A failure writes what was drawn to `.build/reference-image-failures/`. To write the reference images again, then look at each before committing:

```sh
RECORD_REFERENCE_IMAGES=1 script/test
```

## Acid1

The plan's later layout milestone is the CSS1 test `test5526c.htm` (W3C CSS1 test suite, `sec5526c.htm`, last modified 1 December 1998): a `dl` whose `dt` floats left and whose `dd` floats right and holds four floated `li` boxes, a floated `blockquote` and `h1`, a `form` with two radio buttons, and a final paragraph with `clear: both`. What each stage lacks to render it, as of this package's creation:

- HTML: nothing known. `DocumentParser` builds the DOM, including the `style` element's text and the `style` attribute.
- Style (not on main, issue 182): everything. In particular the `font` shorthand with a line height (`font: 10px/1 Verdana, sans-serif`), `em` lengths against a 10 pixel font, percentages kept as percentages (`width: 10.638%`, `41.17%`), `rgb()`, hex and named colors, the `border`, `border-width` (four values), `border-style`, `border-color`, `margin`, and `padding` shorthands, type, id, and descendant selectors (`form p`), the `style` attribute, and a user agent style sheet for `dl`, `dt`, `dd`, `ul`, `li`, `blockquote`, `address`, `h1`, `p`, `form`, and `input`. Selector matching is in `Selectors` and the parser in `CSSParser`; the cascade that uses them is the missing part.
- StyleOutput: replaced elements and form controls are not covered (its `AGENT.md` says so). The two `<input type="radio">` need an intrinsic size (13 by 13 pixels in WebKit, with margins) to take room on their lines, even though the test excludes how widgets look.
- Layout: floats and `clear` (its "Next", item 2): left and right float placement per CSS 2 section 9.5.1, line boxes shortened beside floats, block formatting contexts not overlapping floats, and `clear: both` with clearance. Today floats are laid out in flow, so the whole test stacks vertically. Also atomic inline sizing for the radio buttons, and `line-height: 1.9` on the form's paragraphs (supported).
- Paint: nothing for the boxes once Layout places floats: floats are painted in their own step (CSS 2 appendix E, step 5), with solid borders, backgrounds, and the root's blue background on the canvas. Missing: painting form controls (Acid1 excludes their look, but something should be drawn), and `body` is detected by position, not by name (see Paint's Decisions).
- Typesetting: Verdana ships with macOS, so `font-family: Verdana` resolves; nothing missing for this test.
- DisplayList and Raster: nothing missing.

So the order is Style, then floats and `clear` in Layout, then replaced elements through StyleOutput, Layout, and Paint. Once those land, add `acid1.html` as a sample with WebKit's rendering as the reference, at a looser tolerance for text.

## Conformance

None of its own: the stages carry theirs. The samples are this package's tests; once HTML goes in, web-platform-tests reference tests can be run through `PagePipeline` (render the test and its reference, compare), and the ratchet for them belongs here.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### The tool is named `render-page`, in a package named `RenderPage`

It renders a page, and the name says so without claiming to be the browser. The executable is lowercase with a hyphen, as command-line tools are; the package and library follow the repo's UpperCamelCase package names. Rejected: `Browser` and `browser` (the app is that), `Render` (a verb that every stage could claim), `PNG` (what it writes, not what it does).

### A library holds the pipeline; the executable only reads arguments

Tests cannot import an executable target, and the pipeline is what needs testing. `main.swift` reads `CommandLine.arguments`, prints usage, and reports errors; everything else is in `RenderPage`. Rejected: Swift Argument Parser, a third-party dependency for six flags.

### Inputs are named by flag, one per stage

`--styled-tree`, `--fragment-tree`, `--display-list` say which stage a file comes from, so the tool never guesses from a file's contents, and a new stage at the front (`--html`) is one more flag. A fragment tree needs its styled tree too, because Paint reads colors and borders from it.

### The samples' styled trees are written by hand

Style is not on main, so the styled trees stand in for its output. When Style lands, the test should go through the HTML files, and the hand-written trees should be compared with what Style produces before they are deleted.
