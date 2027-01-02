# RenderPage

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

`render-page`, the end-to-end command-line tool of milestone E-4: a page in, a PNG of its viewport out, running every stage of the rendering pipeline that exists.
Also the `RenderPage` library the tool is a thin shell around, so the pipeline can be tested.

Not here: any stage's own logic.
Each stage is its package's; this package only connects them, reads files, and writes the PNG.

## Contract

Exposed:

- The executable `render-page`.
  `script/run` builds and runs it, passing every argument through; paths are relative to where it is run from.
- `RenderOptions`: the arguments, read with `RenderOptions(arguments:)`, and `RenderOptions.usage`.
  `RenderError` for arguments it cannot read.
- `PagePipeline(viewport:scale:readableFolders:)`, which reads a page's stylesheets and images only from files inside `readableFolders` when it is given: `styledTree(ofHTMLFile:) async` (DocumentLoader's encoding sniffing and parse, then Style's `StyleResolver.styleDocument` for the viewport, with `TextMeasurer` and `FileStylesheetLoader`), `styledPage(ofHTMLFile:) async` (the same with the page's local images, a `StyledPage`: the tree, the images by number, and whether the document is in quirks mode), `fragmentTree(for:isQuirksMode:)` (Layout with Typesetting's `TextMeasurer`), `displayList(for:styledTree:)` (Paint with the system's fonts), `bitmap(of:images:)` (Raster's `CoreGraphicsRasterizer`), `bitmap(of: StyledPage)` (every stage after style, in the page's mode, with its images), and `png(of: RenderOptions.Input) async`.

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

The viewport is the picture: `--width` by `--height` CSS pixels, drawn at `--scale` device pixels per CSS pixel.
A fragment tree keeps the viewport it was laid out for; the picture is still the size the arguments give.

`--html` reads the file as a local file (UTF-8 detection on, no `Content-Type` but `application/xhtml+xml` for a `.xht` or `.xhtml` file, which is parsed as XML), styles it for a viewport of `--width` by `--height` with the user agent style sheet, the page's `style` elements, and the stylesheets it links to (`<link rel=stylesheet>`) and imports (`@import`), read from the file system relative to the HTML file, and goes on as `--styled-tree` does.
Font-relative units (`ex`, `ch`, `cap`, `ic`) use the system's font metrics.
Each `img` element's `src` is resolved against the file's URL and read when it names a local file, decoded with `Images`, and handed to Raster (`LocalImages`); an image that is not a file, missing, or undecodable stays an empty box sized by its attributes.
The images styles name (`StyledTree.imageReferences`) are read the same way, each relative to its stylesheet; one that does not load draws nothing.
An `object` element's `data` is read the same way and shows its image as an `img` would; when it is not a file or not an image, the `object` keeps its fallback content (nested documents are not shown).
Scripts are not run, and nothing outside a `file` URL is fetched.

## Samples

`Tests/Fixtures/samples/<name>.html` is a page; `<name>.json` is the styled tree a browser's cascade gives it (Style's output, `print-styles --json --width 400 --height 300`, corrected by hand where Style differs from browsers: see Decisions); `<name>@<scale>x.png` is what the tool draws from the styled tree in a 400 by 300 viewport.

- `boxes`: a bordered card with a dashed and a centered double-bordered box inside, an `overflow: hidden` box clipping a taller child, a box at half opacity, and the body's background on the canvas.
- `headings-and-paragraphs`: two headings and two paragraphs, one wrapping; also at 2x.
- `images`: an image scaled by its `width` and `height` attributes in a line of text, the same 4 by 2 image (`colors-4x2.png`, a copy of `Images`' `rgba-4x2.png`, with a transparent pixel) at its natural size, a block-level one centered by `auto` margins with a border and padding, and a missing image sized by its attributes.
  Drawn from its HTML only, at 1x and 2x: a styled tree names images but holds none.
- `mixed-inline-text`: italic, bold, a bordered and padded span that breaks across two lines, monospace code in another color and size, and a centered blue paragraph.

`SampleTests` draws each twice, from its styled tree and from its HTML, and compares both with its PNG; it also checks that Style gives each page its styled tree (`mixed-inline-text` is a known issue until Style sizes monospace text as browsers do).
The tolerances are Raster's: 8 per channel and 0.1% of pixels for `boxes`, 48 per channel and 1% of pixels for pages with text.
A failure writes what was drawn to `.build/reference-image-failures/`.
To write the reference images again, then look at each before committing:

```sh
RECORD_REFERENCE_IMAGES=1 script/test
```

## Acid1

The plan's later layout milestone is the CSS1 test `test5526c.htm` (W3C CSS1 test suite, `sec5526c.htm`, last modified 1 December 1998): a `dl` whose `dt` floats left and whose `dd` floats right and holds four floated `li` boxes, a floated `blockquote` and `h1`, a `form` with two radio buttons, and a final paragraph with `clear: both`.
What each stage lacks to render it, as of this package's creation:

- HTML: nothing known.
  `DocumentParser` builds the DOM, including the `style` element's text and the `style` attribute.
- Style (not on main, issue 182): everything.
  In particular the `font` shorthand with a line height (`font: 10px/1 Verdana, sans-serif`), `em` lengths against a 10 pixel font, percentages kept as percentages (`width: 10.638%`, `41.17%`), `rgb()`, hex and named colors, the `border`, `border-width` (four values), `border-style`, `border-color`, `margin`, and `padding` shorthands, type, id, and descendant selectors (`form p`), the `style` attribute, and a user agent style sheet for `dl`, `dt`, `dd`, `ul`, `li`, `blockquote`, `address`, `h1`, `p`, `form`, and `input`.
  Selector matching is in `Selectors` and the parser in `CSSParser`; the cascade that uses them is the missing part.
- StyleOutput: replaced elements and form controls are not covered (its `AGENT.md` says so).
  The two `<input type="radio">` need an intrinsic size (13 by 13 pixels in WebKit, with margins) to take room on their lines, even though the test excludes how widgets look.
- Layout: floats and `clear` (its "Next", item 2): left and right float placement per CSS 2 section 9.5.1, line boxes shortened beside floats, block formatting contexts not overlapping floats, and `clear: both` with clearance.
  Today floats are laid out in flow, so the whole test stacks vertically.
  Also atomic inline sizing for the radio buttons, and `line-height: 1.9` on the form's paragraphs (supported).
- Paint: nothing for the boxes once Layout places floats: floats are painted in their own step (CSS 2 appendix E, step 5), with solid borders, backgrounds, and the root's blue background on the canvas.
  Missing: painting form controls (Acid1 excludes their look, but something should be drawn), and `body` is detected by position, not by name (see Paint's Decisions).
- Typesetting: Verdana ships with macOS, so `font-family: Verdana` resolves; nothing missing for this test.
- DisplayList and Raster: nothing missing.

So the order is Style, then floats and `clear` in Layout, then replaced elements through StyleOutput, Layout, and Paint.
Once those land, add `acid1.html` as a sample with WebKit's rendering as the reference, at a looser tolerance for text.

## Conformance

**web-platform-tests reference tests run under a ratchet** (`ReftestConformanceTests`).
It runs `css/CSS2/box-display` and `css/css-flexbox` so far; `script/bootstrap` fetches the whole of `css/CSS2` and `css/css-flexbox`, with `css/reference`, `css/support`, and the `common` and `resources` folders the subtest counter reads.
The tests of a folder, its subfolders included, are the files WPTSubtests' `WPTTestDirectory` finds whose `kind()` is `.reftest` (a `<link rel=match>` or `rel=mismatch`, no testharness.js), the same pages Layout's not-run-yet count looks at.
A page with a `script` element is not run, since scripts are not, and counts only toward the upstream total.
Each other test page (read by `Reftest` through DocumentLoader) and each reference are rendered through every stage with `PagePipeline` at 800 by 600 and scale 1, with the system's fonts, and compared pixel by pixel; `<meta name=fuzzy>` gives the largest channel difference and the most differing pixels allowed.
A folder's pages are rendered in four shards at once, each rendering a reference once (`ReftestRenderer`), and layout, paint, and raster run on a thread with a 64 MB stack.
A test passes when it matches every `match` and differs from every `mismatch`.
A test with a reference in no folder `script/bootstrap` fetches fails without being rendered (#2934), even when another package has put the reference in the shared suite cache, so the ratchet gives the same result on every machine.
For the same reason a page's stylesheets and images are read only from those folders (#2944): any other file is treated as missing.
Stylesheets and images a page loads are still read from wherever the cache has them (#2944).

The tests expected to fail are listed one per line, by path from the folder, in `Tests/ExpectedFailures/wpt/<folder>.txt`; the ratchet runs on ConformanceRunner, so `CONFORMANCE_RATCHET=tighten script/test` drops those that pass, `CONFORMANCE_RATCHET=record` writes the list of a new folder, and `RENDER_PAGE_WPT_LOG=<file>` appends each test's result and time to a file as it ends.
A page that never finishes rendering cannot be timed out inside the process, so `<folder>.hangs.txt` lists such pages with their issue; they are not run and count as errors, so they are on the folder's list too (in css-flexbox, #1301 and #1307).
A page with a script is skipped as needing scripting.
Results go to the conformance report under CSS, in the row of the folder's spec ("wpt CSS2", "wpt css-flexbox"), which adds up with the other packages' rows of the same name ([the conformance site's CSS page](https://oncemoreintotheabyss.github.io/browser/spec/css/)); the two folders take about two minutes together in a debug build.
Pages named `.xht` or `.xhtml` are read as XHTML, as `--html` reads them.
Pages are rendered as `--html` renders them, with their images and in their document's mode.
`css/CSS2/margin-padding-clear` (684 tests, 16 passing, three minutes) was tried first and left out until rendering is faster; most of its references draw with tables and images.
Add folders one at a time, watching the run's length.

**The rest of each directory the package reports is counted as not run yet** (`WPTNotRunYetTests`), so its row measures the whole directory: `css/CSS2`, and the CSS painting modules' directories (#912), which no ratchet runs yet: `css/css-backgrounds`, `css/css-borders`, `css/css-images`, `css/css-masking`, `css/compositing`, `css/filter-effects`, `css/css-shadow`, `css/css-text-decor`, `css/css-ui`, `css/css-image-animation`, `css/css-will-change`, `css/fill-stroke`, and `css/css-painting`, each a row named after its directory.
`script/bootstrap` fetches each whole.
Each is one record, WPTSubtests' `WPTDirectoryCases` over the directory less the reftests the ratchet reports: every other reftest is one skipped case, and every testharness.js file its subtests as the counter finds them.
A folder added to the ratchet leaves the directory's record by itself.
The `parsing` folders Style runs and reports in rows of the same names (`styleFolders`: the `parsing` folders of `css-backgrounds`, `css-borders`, `css-images`, `css-text-decor`, `css-ui`, `css-will-change`, and `filter-effects`) are left out too.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
