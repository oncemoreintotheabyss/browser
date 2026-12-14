# Hit testing walks the fragment tree from the root, later children first (they are painted later), searching children even outside their parents, and gives the deepest fragment with a styled node; a line box or anonymous box gives its nearest ancestor with one

Paint draws floats and positioned boxes in another order, so a point over overlapping floats or positioned boxes may find the wrong one.
