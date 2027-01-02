# Layout and paint

From a styled tree to pixels. Packages: `Layout`, `Paint`, `DisplayList`, `Raster`, `Images`, `RenderPage`. Text measuring is in [text](text.md). Back to [the system map](SYSTEM.md).

## What works

- **Boxes.** `Layout` builds the box tree (block and inline boxes, anonymous boxes, `display: none` and `contents`).
- **Block layout.** The CSS 2 visual formatting model: containing blocks, widths and margins including `auto`, percentages, `box-sizing`, min and max sizes, the `min-content`, `max-content`, and `fit-content` widths, `stretch` widths and heights, heights from content, and margin collapsing in all its cases.
- **Inline layout.** Each paragraph is handed to Typesetting, which breaks lines by the Unicode line breaking algorithm (with `word-break` and `overflow-wrap`), reorders bidirectional text, and shapes whole runs. Layout does white space processing for every `white-space-collapse` value, inline boxes split across lines, line height and every `vertical-align` value, `text-align`, `text-overflow`, `-webkit-line-clamp`, and inline-blocks.
- **Floats and `clear`**, and relative positioning.
- **List markers.** Outside markers sit before the list item's first line, on its baseline, without moving it; inside markers are the first thing on the line.
- **Flexbox.** Rows and columns, reversed or not, on one line or wrapping; growing and shrinking with min and max sizes; `order`; gaps; `justify-content`, `align-items`, `align-self` (`baseline` included), and `align-content`; auto margins; text in a flex container as an anonymous item; images as items, at their flexed sizes and through their ratios. Absolutely positioned children, placed where the container would align a sole item. Not yet: `last baseline` and a flex container's own baseline.
- **Grid.** Templates with lengths, percentages, `fr`, `minmax()`, `fit-content()`, `repeat()`, and the content-sized keywords; implicit tracks; placement by line numbers and spans and by auto-placement (rows or columns, sparse or dense); gaps; and items stretched or aligned in their areas.
- **Tables.** Rows and cells in columns sized by the automatic algorithm from cells, `col`, and `colgroup`, percentages included, tables that shrink to fit or fill a given width, header and footer groups, anonymous tables, rows, and cells (an absolutely positioned child of a row is in one), captions above or below the table's border, collapsed borders, backgrounds on columns and rows, `empty-cells`, and `vertical-align` in cells.
- **Fieldsets.** A fieldset's legend is laid out over its top border, and the fieldset's contents below it. Not yet: Paint still draws the top border straight through the legend.
- **Absolute and fixed positioning.** Boxes leave normal flow and are placed in their containing block (the nearest positioned ancestor's padding box, or the viewport) by CSS 2's width and height equations, from their static position when their insets are `auto`.
- **Zoom.** The `zoom` property lays out and paints an element and its descendants larger or smaller: every length, and an image's natural size, is multiplied by the zooms of the element and its ancestors.
- **Paint.** `Paint` walks the fragment tree in CSS 2's painting order (Appendix E): canvas background propagated from the root or body, backgrounds, borders in every line style, rounded corners (`border-radius`, on backgrounds, borders, box shadows, images, and `overflow` clips), text, text decorations (link underlines, overlines, line-throughs, propagated from ancestors in each box's own color, style, and thickness), `visibility`, `opacity`, `overflow` clipping, paint and layout containment (`contain: paint`, `layout`), 2D transforms, boxes moved along an `offset-path`, floats, and stacking contexts with `z-index`.
- **Text positions and selection.** Each text fragment says which offsets of its DOM text node it shows (through white space collapsing), where the caret goes between its characters (right-to-left included), and its bidi level, so the Swift engine hit tests a point to a DOM position and Paint highlights a selection behind the text, line by line.
- **The display list.** `DisplayList` is plain-data drawing commands with its own geometry, so Paint and Raster never share objects.
- **Raster.** `Raster` draws a display list with CoreGraphics and CoreText at any scale, skipping commands outside the visible area, and encodes PNGs. In the browser it draws 1024-pixel bands off the main actor and caches them, about 3 ms per band.
- **Images.** `Images` sniffs and decodes the web's image formats with ImageIO, including partial and animated images. An `<img>` is a replaced element: its `width`, `height`, `align`, `hspace`, `vspace`, and `border` attributes are presentational hints, Layout sizes it from them, its CSS sizes, and its natural size and ratio or `aspect-ratio` (CSS 2's rules, `min-*` and `max-*` included), inline, block-level, or floating, and Paint draws it into its content box as `object-fit` and `object-position` say. The Swift engine fetches every image through Fetch before showing the page. An image that fails is an empty box sized by its attributes. An `<object>` whose `data` is an image is replaced the same way; one whose `data` is anything else shows its fallback content, since nested documents are not shown.
- **A tool.** `render-page` takes an HTML file (or any intermediate stage) and writes a PNG.

## How it is tested

Layout tests compare exact fragment geometry, using a fake font with fixed metrics, so results do not depend on installed fonts. Raster and the sample pages compare PNGs against reference images with a small tolerance, because antialiasing differs slightly between machines. Some layout cases are ported from WPT's CSS 2 tests. There is no ratchet over an upstream suite yet: WPT's layout tests are reference-image tests that need the whole pipeline.

## What does not work yet

- Sticky positioning (laid out as static).
- `unicode-bidi`: Style does not compute it yet.
- `text-transform` by the rules of one language, such as the Turkish dotless i: Layout is not told the text's language ([#4054](https://github.com/oncemoreintotheabyss/browser/issues/4054)). Nor does `math-auto` change anything ([#4052](https://github.com/oncemoreintotheabyss/browser/issues/4052)).
- In grids, baseline alignment, and `subgrid`.
- `aspect-ratio` on boxes that are not images.
- For images: `alt` text for a broken image, `srcset` and `<picture>`, image list markers, animation, absolutely positioned images placed by `right` or `bottom`. A `<canvas>` is a replaced element sized by its `width` and `height` attributes (300 by 150 by default) and draws nothing. A text `<input>` and a `<textarea>` are replaced elements sized in characters by `size`, `cols`, and `rows`, and draw nothing either: no border, no text. Other replaced elements (video, the other form controls) are not replaced yet.
- A transformed box is not yet the containing block of the absolutely and fixed positioned boxes in it ([#2748](https://github.com/oncemoreintotheabyss/browser/issues/2748)), and clicks and selection land where it was before the transform ([#2750](https://github.com/oncemoreintotheabyss/browser/issues/2750)).
- `text-overflow: fade` ([#4218](https://github.com/oncemoreintotheabyss/browser/issues/4218)).
- Wavy text decorations (drawn straight), `text-underline-position`, and skipping ink under descenders. Rounded corners on the pieces of a broken inline box round every piece.
- Incremental layout: every change relays out the whole page, which takes seconds for a long page in a debug build.
- Acid1. `Packages/RenderPage/AGENT.md` lists exactly what each stage lacks to render it.

## Decisions worth knowing

- **Contracts first.** `StyleOutput`, the fragment tree, and `DisplayList` were defined with hand-written fixtures before the stages on either side existed, so each stage was built in parallel against fixtures.
- **Pixel snapping happens in Paint.** Edges of backgrounds, borders, and clips are snapped to device pixels; text baselines are snapped vertically only.
- **Banded drawing.** A whole-page bitmap would exceed the 16,384-pixel surface limit on long pages and redraw everything on every change.
- **An image is part of the styled tree.** Whoever builds the tree loads and decodes the images first; each replaced element carries its image's number and natural size (`StyleOutput.ReplacedContent`), so Layout and Paint read everything from the tree and fixtures stay plain data. The decoded images travel beside the display list to Raster under those numbers.
- **Images are decoded to sRGB**, because the display list's colors are sRGB only; wide-gamut images are clipped for now.

## Read more

- `Packages/Layout/AGENT.md`, `Packages/Paint/AGENT.md`, `Packages/DisplayList/AGENT.md`, `Packages/Raster/AGENT.md`, `Packages/Images/AGENT.md`, `Packages/RenderPage/AGENT.md`
- Issues 119, 153, 186, 192, 204, 371
