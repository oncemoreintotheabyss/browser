# Size containment is two switches, not a second layout

(issue 1128): `BlockHeight.ignoresContents` makes an `auto` height 0, and `IntrinsicWidths` measures a contained box with its children removed (so a grid's columns still count).
The contents are then laid out as usual inside that size and overflow it.
Rejected: laying the box out a second time without its children to get its height, which doubles the work for every contained box to serve only grids with fixed rows (issue 1170).
Layout containment (issue 1169) is likewise read where each of its effects already lives (`Box.establishesBlockFormattingContext`, the containing block search in `AbsolutePositioning`, `AtomicBaseline`); its stacking context is Paint's (issue 1220), and a contained block deeper inside an inline-block still gives it a baseline (issue 1221).
