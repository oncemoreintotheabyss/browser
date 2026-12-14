# A fallback font is named by its PostScript name, even when Raster cannot find it

When CoreText falls back to a font outside the request, the run's `Font` is made from that CoreText font: PostScript name, size, and variation axes.
On macOS 27.2, shaping from Helvetica, every script tested (Hebrew, Arabic, Japanese, Chinese, Korean, Cyrillic, Greek, Devanagari, Thai, emoji, mathematical operators) falls back to a publicly named font, and `FontFallbackTests` holds that line.
Should CoreText ever fall back to a private face (a name starting with a dot), the run still carries that name, and Raster, by its contract, draws nothing for it.
Rejected: replacing such a run with one in a public font, which means doing fallback by hand for exactly the cases CoreText knows best.
The fix belongs in `DisplayList.FontSource` (see the generic families decision).

A run in a font the request named gets the request's own `Font` value back, matched by PostScript name, so a font loaded from data will keep its `FontSource.loaded` identifier.
