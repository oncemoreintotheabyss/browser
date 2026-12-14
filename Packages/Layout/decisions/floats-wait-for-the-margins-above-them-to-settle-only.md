# Floats wait for the margins above them to settle only at the top of their container

A float met while its container's top margin still collapses with the margins inside it (nothing with a border, padding, or a line has come yet) is queued, and placed where the first such thing puts the container's top: in `<body><div style="float: left"></div><p>`, at the top of the body, below the paragraph's top margin collapsed with the body's.
A float met later goes right away, below the margins gathered so far.
If its container ends with the float still queued and its own top collapses with its parent's, the float stays queued for the parent; its fragment is put where it would go with nothing in the way and moved once the float is placed (`ProvisionalFloats`).
A block with `clear` that would clear a queued float places it first and then always gets clearance.
This is what browsers do: web-platform-tests `clear-clearance-calculation-001` and `adjoining-float-before-clearance` show both halves.
CSS 2 only says how high a float may go.
