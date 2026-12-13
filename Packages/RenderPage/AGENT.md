# RenderPage

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

`render-page`, the end-to-end command-line tool of milestone E-4: a page in, a PNG of its viewport out, running every stage of the rendering pipeline that exists. Also the `RenderPage` library the tool is a thin shell around, so the pipeline can be tested.

Not here: any stage's own logic. Each stage is its package's; this package only connects them, reads files, and writes the PNG.

## Contract

Exposed:

- The executable `render-page`. `script/run` builds and runs it, passing every argument through; paths are relative to where it is run from.
- `RenderOptions`: the arguments, read with `RenderOptions(arguments:)`, and `RenderOptions.usage`. `RenderError` for arguments it cannot read.
- `PagePipeline(viewport:scale:)`: `styledTree(ofHTMLFile:) async` (DocumentLoader's encoding sniffing and parse, then Style's `StyleResolver.styleDocument` for the viewport, with `TextMeasurer` and `FileStylesheetLoader`), `styledPage(ofHTMLFile:) async` (the same with the page's local images, a `StyledPage`: the tree, the images by number, and whether the document is in quirks mode), `fragmentTree(for:isQuirksMode:)` (Layout with Typesetting's `TextMeasurer`), `displayList(for:styledTree:)` (Paint with the system's fonts), `bitmap(of:images:)` (Raster's `CoreGraphicsRasterizer`), `bitmap(of: StyledPage)` (every stage after style, in the page's mode, with its images), and `png(of: RenderOptions.Input) async`.

Consumed: `DocumentLoader` and `TransportResponse` from DocumentLoader, `StyleResolver`, `MediaEnvironment`, and `StylesheetLoading` from Style, `CSSStylesheetDecoding` from CSSParser, `Encoding` from TextEncoding, `WebURL`, `DocumentLayout` from Layout, `DocumentPainter` from Paint, `CoreGraphicsRasterizer` and `PNGEncoder` from Raster, `TextMeasurer` from Typesetting, and the JSON forms of `StyledTree`, `FragmentTree`, and `DisplayList`.

## Entry points

```sh
script/run --html page.html --output page.png [--width 800] [--height 600] [--scale 1]
script/run --styled-tree page.json --output page.png [--width 800] [--height 600] [--scale 1]
script/run --styled-tree page.json --fragment-tree fragments.json --output page.png
script/run --display-list list.json --output list.png
```

| Starts from | Stages it runs |
|---|---|
| `--html` (an HTML file) | parse, style, layout, paint, raster |
| `--styled-tree` (StyleOutput's JSON) | layout, paint, raster |
| `--styled-tree` with `--fragment-tree` (Layout's JSON) | paint, raster |
| `--display-list` (DisplayList's JSON) | raster |

The viewport is the picture: `--width` by `--height` CSS pixels, drawn at `--scale` device pixels per CSS pixel. A fragment tree keeps the viewport it was laid out for; the picture is still the size the arguments give.

`--html` reads the file as a local file (UTF-8 detection on, no `Content-Type`), styles it for a viewport of `--width` by `--height` with the user agent style sheet, the page's `style` elements, and the stylesheets it links to (`<link rel=stylesheet>`) and imports (`@import`), read from the file system relative to the HTML file, and goes on as `--styled-tree` does. Font-relative units (`ex`, `ch`, `cap`, `ic`) use the system's font metrics. Each `img` element's `src` is resolved against the file's URL and read when it names a local file, decoded with `Images`, and handed to Raster (`LocalImages`); an image that is not a file, missing, or undecodable stays an empty box sized by its attributes. An `object` element's `data` is read the same way and shows its image as an `img` would; when it is not a file or not an image, the `object` keeps its fallback content (nested documents are not shown). Scripts are not run, and nothing outside a `file` URL is fetched.

## Samples

`Tests/Fixtures/samples/<name>.html` is a page; `<name>.json` is the styled tree a browser's cascade gives it (Style's output, `print-styles --json --width 400 --height 300`, corrected by hand where Style differs from browsers: see Decisions); `<name>@<scale>x.png` is what the tool draws from the styled tree in a 400 by 300 viewport.

- `boxes`: a bordered card with a dashed and a centered double-bordered box inside, an `overflow: hidden` box clipping a taller child, a box at half opacity, and the body's background on the canvas.
- `headings-and-paragraphs`: two headings and two paragraphs, one wrapping; also at 2x.
- `images`: an image scaled by its `width` and `height` attributes in a line of text, the same 4 by 2 image (`colors-4x2.png`, a copy of `Images`' `rgba-4x2.png`, with a transparent pixel) at its natural size, a block-level one centered by `auto` margins with a border and padding, and a missing image sized by its attributes. Drawn from its HTML only, at 1x and 2x: a styled tree names images but holds none.
- `mixed-inline-text`: italic, bold, a bordered and padded span that breaks across two lines, monospace code in another color and size, and a centered blue paragraph.

`SampleTests` draws each twice, from its styled tree and from its HTML, and compares both with its PNG; it also checks that Style gives each page its styled tree (`mixed-inline-text` is a known issue until Style sizes monospace text as browsers do). The tolerances are Raster's: 8 per channel and 0.1% of pixels for `boxes`, 48 per channel and 1% of pixels for pages with text. A failure writes what was drawn to `.build/reference-image-failures/`. To write the reference images again, then look at each before committing:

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

**web-platform-tests reference tests run under a ratchet** (`ReftestConformanceTests`). `script/bootstrap` fetches the folders it runs, `css/CSS2/box-display` and `css/css-flexbox` so far, with `css/CSS2/support`, `css/reference`, and `css/support`. The tests of a folder, its subfolders included, are the files WPTSubtests' `WPTTestDirectory` finds whose `kind()` is `.reftest` (a `<link rel=match>` or `rel=mismatch`, no testharness.js), the same pages Layout's not-run-yet count looks at. A page with a `script` element is not run, since scripts are not, and counts only toward the upstream total. Each other test page (read by `Reftest` through DocumentLoader) and each reference are rendered through every stage with `PagePipeline` at 800 by 600 and scale 1, with the system's fonts, and compared pixel by pixel; `<meta name=fuzzy>` gives the largest channel difference and the most differing pixels allowed. A folder's pages are rendered in four shards at once, each rendering a reference once (`ReftestRenderer`), and layout, paint, and raster run on a thread with a 64 MB stack. A test passes when it matches every `match` and differs from every `mismatch`.

The tests expected to fail are listed one per line, by path from the folder, in `Tests/ExpectedFailures/wpt/<folder>.txt`; the ratchet runs on ConformanceRunner, so `CONFORMANCE_RATCHET=tighten script/test` drops those that pass, `CONFORMANCE_RATCHET=record` writes the list of a new folder, and `RENDER_PAGE_WPT_LOG=<file>` appends each test's result and time to a file as it ends. A page that never finishes rendering cannot be timed out inside the process, so `<folder>.hangs.txt` lists such pages with their issue; they are not run and count as errors, so they are on the folder's list too (in css-flexbox, #1301 and #1307). A page with a script is skipped as needing scripting. Results go to the conformance report as "wpt css reftests" under CSS ([the conformance site's CSS page](https://oncemoreintotheabyss.github.io/browser/spec/css/)); the two folders take about two minutes together in a debug build. Pages are read as HTML even when they are `.xht` or `.xhtml` (#1308), and rendered without images and in no-quirks mode (#1258); many expected failures are for those reasons. `css/CSS2/margin-padding-clear` (684 tests, 16 passing, three minutes) was tried first and left out until rendering is faster; most of its references draw with tables and images. Add folders one at a time, watching the run's length.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- A page is parsed and styled with scripting enabled (issue 1355), one value (`PagePipeline.scripting`) for the parser's `noscript` and the `scripting` media feature, so `noscript` is hidden and `canvas` replaced, as in SwiftEngine and the browsers WPT is written for, though no script runs here. Choosing it moved no reftest at the pinned commit. Rejected: disabled for both, which would show fallback content no scripted page expects.
- The reftest ratchet counts the css-flexbox reftests; Layout's "wpt css-flexbox" row counts the folder's check-layout pages and its other tests, and stops counting the reftests as not run in #1302, so no test is counted twice. Both pick pages with `WPTTestDirectory` and `kind()`, a test-only dependency, so the sets cannot drift. A page with any `script` is not run: telling a script that only answers a click from one that changes the page at load needs a JavaScript parser. Rejected: one ratchet test per subfolder, which would spread a folder's list over many files; shards inside the test give the same speed.
- `--html` lays a document with no doctype out in quirks mode (issue 1131); limited-quirks mode has none of Layout's quirks, so it lays out as no-quirks. A styled tree read from JSON does not carry its document's mode and is laid out in no-quirks mode. The reftest runner still lays out `styledTree(ofHTMLFile:)` without images, so in no-quirks mode: moving it to `styledPage` draws images too, which turned `containing-block-030.xht` from passing to failing, a measurement change of its own, #1258 (every page it runs has a doctype).
- Linked and imported stylesheets are read from the file system by `FileStylesheetLoader`: a `link`'s URL resolves against the HTML file's URL (not a `base` element's), an `@import`'s against its stylesheet's, only `file` URLs are read, and the bytes are decoded by CSSParser's `CSSStylesheetDecoding` with the page's encoding as the fallback; a file that cannot be read is left out. Style's loading is asynchronous, so `styledTree(ofHTMLFile:)` and `png(of:)` are too; the tool's top-level code awaits them. Rejected: fetching `http` links, which would make a local rendering depend on the network.

### Images are read from local files, before layout, numbered in tree order

`--html` loads every `img` before laying out, synchronously, since the tool draws one picture and has nothing to show in between. `src` is resolved with `WebURL` against the file's own URL, and only `file` URLs are read: the tool does not touch the network, so a sample's picture cannot depend on it. Each distinct URL is decoded once and numbered from 1 in tree order, `img` and `object` elements together, so the same page always gives the same display list. An `object`'s file counts as an image when its bytes decode as one, whatever its extension: a local file has no `Content-Type`, and its `type` attribute is not read. Rejected: a `--image` flag for styled-tree inputs (a styled tree names images by number only); load the HTML for that.

### The samples' styled trees were checked against Style and replaced by its output

When Style landed, each sample's HTML was styled with `print-styles --json --width 400 --height 300` and compared with the hand-written tree. Every difference but one was Style being right, so the trees are now Style's output:

- The `head` holds its `style` element and the white space text around it, and the white space between `head` and `body` is a text node of `html` (the parser's "after head" rules). The hand-written trees had left them out.
- The white space after `</body>` and `</html>` is all in the body's last text node, three line feeds, not two ("after body" processes white space with "in body" rules).
- `border: 2px dashed black` sets the border colors to black; the hand-written trees had left them at `currentcolor`, which drew the same.
- Named colors have their exact components (`tomato`'s green is 99/255, not 0.388), and `h2`'s margins are 0.83 × 24 as a double.

The one difference that is Style being wrong: `code` is `font-family: monospace` at the initial `medium`, which Style computes to 16 pixels. Every browser gives `medium` monospace text 13 pixels (the default fixed-width font size). `mixed-inline-text.json` keeps 13 by hand, the reference image shows 13, and the test that compares Style's output with the tree is a known issue until Style does the same. Drawn from HTML, the sample is still within the text tolerance: only the six characters of `code()` and the period after them move.

The trees are kept rather than deleted, as the earlier decision planned: they test layout, paint, and raster apart from Style, and they are what the reference images are recorded from.

### `--html` reads the file through DocumentLoader, without a transport

`DocumentLoader.document(from:isLocal:)` with the file's bytes, no `Content-Type`, and `isLocal: true`: the same encoding sniffing a browser applies to a local file, synchronously, so `PagePipeline` stays a set of plain functions. Rejected: `DocumentParser` with the bytes decoded as UTF-8 (skips sniffing, so a `windows-1252` page would read wrongly), and `DocumentLoader.load` (async, for one file read).

### The tool is named `render-page`, in a package named `RenderPage`

It renders a page, and the name says so without claiming to be the browser. The executable is lowercase with a hyphen, as command-line tools are; the package and library follow the repo's UpperCamelCase package names. Rejected: `Browser` and `browser` (the app is that), `Render` (a verb that every stage could claim), `PNG` (what it writes, not what it does).

### A library holds the pipeline; the executable only reads arguments

Tests cannot import an executable target, and the pipeline is what needs testing. `main.swift` reads `CommandLine.arguments`, prints usage, and reports errors; everything else is in `RenderPage`. Rejected: Swift Argument Parser, a third-party dependency for six flags.

### Inputs are named by flag, one per stage

`--styled-tree`, `--fragment-tree`, `--display-list` say which stage a file comes from, so the tool never guesses from a file's contents, and a new stage at the front (`--html`) is one more flag. A fragment tree needs its styled tree too, because Paint reads colors and borders from it.

### The samples' styled trees are written by hand

(Superseded: they are Style's output now, see above.) Style is not on main, so the styled trees stand in for its output. When Style lands, the test should go through the HTML files, and the hand-written trees should be compared with what Style produces before they are deleted.
