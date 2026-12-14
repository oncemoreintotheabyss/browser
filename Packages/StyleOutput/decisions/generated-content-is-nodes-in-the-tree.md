# Generated content is nodes in the tree

`::before`, `::after`, and `::marker` are element nodes with text children, told apart by `StyledNodeOrigin.pseudoElement`.
Rejected: a `content` property on the element for Layout to expand.
Layout would need the pseudo-element's own computed style, which only the cascade can produce, and counters, which need a walk of the whole document.
With nodes, Layout needs no special case to lay them out.
A marker still needs positioning rules of its own (`list-style-position`), which is why its origin says it is one.
