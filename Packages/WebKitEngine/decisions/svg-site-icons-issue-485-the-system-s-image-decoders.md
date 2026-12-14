# SVG site icons (issue 485): the system's image decoders cannot read SVG, so `WebKitVectorIcon` has the page draw one: an `Image` decoded in the `defaultClient` world, drawn on a canvas of `IconLink.preferredPixelSize` and read back with `toDataURL("image/png")`

Vector icons are ranked first (`includesVector`).
An SVG from another origin without CORS taints the canvas, and so does a `file:` one; then the next candidate is tried.
Seen while building it: `URL(string:)` encodes a `data:` URL that has spaces again, `%3C` becoming `%253C`, so icon `href`s go through `url(fromHref:)`, which encodes only the spaces.
On CI's virtual machines (macOS 27.0.1) no canvas can be read back (`toDataURL` gives `"data:,"`), so there the next icon is used; the tests check for that first (`CanvasEncoding`) and expect a drawn icon only where a canvas works, as a known issue elsewhere.
