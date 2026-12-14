# Floats are painted in their own step before Layout places them

A box whose computed `float` is not `none` is skipped by the block background and inline content walks and painted whole in step 5 of appendix E, found from `ComputedStyle.float`, so no fragment field is needed.
Layout still lays floats out in flow, so today the only visible change is order where boxes overlap; when Layout floats them, Paint is already right.
A float's own floats and inline content are painted with it; its positioned descendants still go to the stacking context around it.
