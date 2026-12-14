# A float goes on the line it is met on if it fits beside what is there

A float in an inline formatting context goes at the top of the line it is met on when its margin box fits beside the line's content so far (its collapsible spaces left out) in the space the floats leave, or when the line is empty; otherwise it, and every float after it on that line, goes below the line.
A line's width beside floats is found over the strut's height; a line that turns out taller is not checked again.
A line whose content overflows the space beside a float moves down to where the next float ends and is tried again (section 9.5).
Tab stops are still measured from the start of the line, not from the content edge, beside a left float.
