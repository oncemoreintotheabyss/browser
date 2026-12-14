# Border sides that differ are painted in a group, then cut to the band

When the sides differ in color, or any has a style other than a solid line, each side's part of the box is filled, without antialiasing and replacing what is under it, inside a transparency layer that is clipped to the band.
The band's antialiased edge is therefore applied once.
Rejected: clipping to each side's part and filling the band four times.
Where two sides both touch a pixel on the band's curved edge, that pixel is blended twice and comes out heavier than the same border in one color; `BorderTests.roundedSidesTogetherCoverWhatOneColorCovers` caught it.
Rejected: antialiasing the joins by filling each side's part antialiased: two half-covered fills leave the background showing through as a faint diagonal line.

When every side is one fill (`solid`, `inset`, `outset`: the usual multi-colored border), the joins are antialiased anyway, without that line: inside the same clipped layer the first side's color fills the whole band (not antialiased, since the clip does that once), and each later side's part is filled over it with antialiasing.
A pixel on a join is then a blend of the two sides' colors, as in browsers, and the band is always wholly covered underneath.
Sides with patterns or lines of their own (`dashed`, `dotted`, `double`, `groove`, `ridge`) keep the cut joins, since a base color would show through their gaps; their joins are jagged at 1x.
A border of one color takes neither path and is a single fill.

A side's part of the box is a six-cornered polygon: the two outer corners, the two corners of the padding box, and, where the padding box's corner is itself rounded, the far corner of that curve's bounding box.
Rejected: half planes through the outer and inner corners.
They are unbounded, and reach the band on the far side of the box.
