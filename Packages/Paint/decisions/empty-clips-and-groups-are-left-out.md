# Empty clips and groups are left out

When nothing is painted between a push and its pop, both are dropped.
A clip around an element with no painted content is common (every `overflow: hidden` box is clipped once in each painting step) and an empty pair costs Raster a save and restore.
Rejected: deciding ahead whether a subtree paints anything, which duplicates every painting rule.
