# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- render-page's tests run web-platform-tests css/CSS2/box-display reference tests under a ratchet, reported to the conformance report.
- Added images to --html: img elements read from local files beside the page, with an images sample.
- render-page reads linked and imported stylesheets from beside the HTML file, and uses real font metrics for font-relative units.
- Replaced the samples' hand-written styled trees with Style's output, keeping browsers' 13 pixel `code` by hand; the samples are drawn from their HTML too.
- Added `render-page --html FILE`: parse with DocumentLoader's encoding sniffing, style with Style, then layout, paint, and raster.

- Added to `AGENT.md` what each stage lacks to render Acid1.
- Added `render-page` and `script/run`: a styled tree, fragment tree, or display list in, a PNG out, through layout, paint, and raster, with three sample pages and their reference images.
- Generated the RenderPage package.
