# Borders are one command for the whole box

`drawBorder` carries the border box with its radii and four `BorderEdge` values (width, color, style).
Rejected: one command per side.
How two sides meet at a corner (the diagonal join, and the curve when there is a radius) depends on both of them, so a rasterizer needs them together.
`BorderStyle` lists every CSS style that draws something from the start, since adding cases later would be a contract change for every consumer's `switch`.
How a style looks (the length of a dash, the shade of a groove) is the rasterizer's choice, as CSS leaves it to the browser.
`none` and `hidden` are a width of zero, not a style.
Not covered yet: `border-image`, and outlines (an outline can be expressed as a second `drawBorder` on a larger box).
