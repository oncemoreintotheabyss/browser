# Grid track sizing is section 12 in a simplified form

`GridTrackSizing` keeps section 12's order (fixed sizes, intrinsic sizes from items, maximize, expand flexible tracks, stretch `auto` tracks) but not all of its detail: an item spanning several tracks shares what they lack equally (not by the spec's per-function passes), spanning items are skipped when they cross a flexible track, and `fr` sizes come from leftover space with the "too small" tracks made inflexible, or with no definite space from the largest contribution per `fr`.
Rows are sized from items' heights at their final widths.
As with flex and tables, the grid container is a block; only its contents are grid layout, each item a block at its area's size.
Rejected: the full algorithm in one go, which needs named lines, baselines, and subgrid to be worth its size.
Each gap is an issue.
