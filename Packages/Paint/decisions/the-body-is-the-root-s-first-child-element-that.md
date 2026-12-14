# The body is the root's first child element that has a box

The canvas takes the body's background when the root's is transparent, and CSS names the element: "the root element's first HTML BODY or XHTML body child element".
The styled tree has no element names, so Paint takes the first box child of the root fragment whose node is an element child of the root.
For a document the HTML parser builds, the root's element children are `head` (`display: none`, no box) and `body`, so it is right.
It is wrong if script puts another displayed element before `body`, or styles `head` as displayed.
Rejected: a heuristic on the styled tree alone (the second element child), which is wrong for a document without `head`.
What is needed: `StyleOutput` marking the body element (a field on the tree, or the element's local name in `StyledNodeOrigin`), which also serves `overflow` propagation to the viewport.
