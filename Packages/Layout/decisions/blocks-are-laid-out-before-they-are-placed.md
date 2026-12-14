# Blocks are laid out before they are placed

`BlockLayout.layout` returns a block's fragment and its collapsing margins; the parent's `BlockFlow` places it.
The fragment's relative coordinates mean a placed subtree never needs touching again.
Floats added a position passed down into each child as well (see "Blocks know where they are in their block formatting context"); the collapsing margins still come back up the same way, and `BlockFlow` still decides where each child goes.
