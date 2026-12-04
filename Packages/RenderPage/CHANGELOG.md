# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Replaced the samples' hand-written styled trees with Style's output, keeping browsers' 13 pixel `code` by hand; the samples are drawn from their HTML too.
- Added `render-page --html FILE`: parse with DocumentLoader's encoding sniffing, style with Style, then layout, paint, and raster.

- Added to `AGENT.md` what each stage lacks to render Acid1.
- Added `render-page` and `script/run`: a styled tree, fragment tree, or display list in, a PNG out, through layout, paint, and raster, with three sample pages and their reference images.
- Generated the RenderPage package.
