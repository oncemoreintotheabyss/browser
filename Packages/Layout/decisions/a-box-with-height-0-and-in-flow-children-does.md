# A box with `height: 0` and in-flow children does not collapse through

Section 8.3.1 lists the pairs of margins that are adjoining.
A box's own top and bottom margins are a pair only when it has "no in-flow children", and a last child's bottom margin adjoins its parent's only "if the parent has 'auto' computed height".
So for `height: 0` with children there is no chain from the box's top margin to its bottom margin, and Layout does not collapse them.
The informative note further down the section ("A box's own margins collapse if [...] it has a 'height' of either 0 or 'auto' [...] and all of its in-flow children's margins (if any) collapse") reads the other way, and so do browsers.
The normative list wins here; `cases/margin-collapse/zero-height-box-with-a-child` pins the result and says what browsers do.
If wpt disagrees once it can run, change `MarginAdjacency.ownMarginsAdjoin` and that fixture.
