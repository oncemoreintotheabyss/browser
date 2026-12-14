# The canvas covers the whole content: the fragment tree handed to Paint has the content's size as its viewport, since Paint fills the larger of the viewport and the root's border box, and a scrolling page is taller than its viewport

Paint should learn about the scrollable area itself.
