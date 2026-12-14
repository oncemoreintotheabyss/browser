# The selection highlight is painted with each text fragment, as tall as its line

A highlight is a `fillRectangle` right before the selected text fragment's glyphs, so it is over the backgrounds of the boxes the text is in and under the text, and it is clipped and made transparent with the text.
It is as tall as the line box, so a selection over several lines is one block of color, as in browsers; its width comes from Layout's caret positions, so Paint shapes nothing to find it.
The selection is named in styled text nodes and offsets into their text, which Paint already reads; the caller turns a DOM range into that.
Rejected: a separate list of highlight rectangles drawn under the whole page (the backgrounds would hide it), or over it with a blending mode (CSS Pseudo 4 paints `::selection` backgrounds under the text, and Raster has no blending modes).
Not done: `::selection` styles (the computed style has none), so the color is the caller's and the text keeps its own color.
A highlight painted before a fragment can sit over the overhang of the glyphs before it on the line.
