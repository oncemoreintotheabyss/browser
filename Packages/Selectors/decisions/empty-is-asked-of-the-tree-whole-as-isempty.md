# `:empty` is asked of the tree whole, as `isEmpty`

Emptiness depends on text nodes, and the protocol speaks of elements only.
Rejected: first and last child reads that return any node, which would bring node kinds and text into the protocol for one pseudo-class.
Whether white space counts as text is the conformer's decision: Level 4 says it does not, no browser agrees, and wpt expects the old behavior, so `DOMSelectorTree` counts it.
