# A fieldset's rendered legend is a box beside its children, and the fieldset's fragment keeps its real top border

(issue 1218): `Box.renderedLegends` holds it out of the children (which are the anonymous fieldset content box's), `RenderedLegend` lays it out, and its fragment is the fieldset fragment's first child, in the border area.
The contents are laid out as if the top border were the legend's room, so when the legend spills past the border the fragment's `paddingBox` and `contentBox` start that much above the contents (Paint, issue 1284; absolute positioning, issue 1286).
Rejected: reporting the room as the top border, which Paint would draw as a thick band; a field on `BoxFragment`, a contract change.
The spill comes off `height`, `min-height`, and `max-height` under either `box-sizing`, as Gecko reads "subtracted from the 'block-size'".
A legend's percentage heights are `auto`.
