# Text decorations are the element's own, and in a group of their own

`text-decoration-line` and its partners are not inherited; CSS Text Decoration 3 instead has a box's decorations drawn across the text of its in-flow inline descendants, by the box's own color, style, and thickness.
The computed style carries each element's own values, as the cascade gives them, and Paint does the propagation, since it depends on which boxes are atomic inlines, floats, or out of flow.
Rejected: an "applied decorations" list computed by Style, which is not a computed value and would duplicate the layout facts Paint already reads.
They are a group of their own (`DecorationGroup`), not inherited and rarely set, so most elements share the initial group.
`text-underline-position` and `text-decoration-skip-ink` are not here yet.
