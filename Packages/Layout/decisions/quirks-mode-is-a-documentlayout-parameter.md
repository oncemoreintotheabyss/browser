# Quirks mode is a `DocumentLayout` parameter

(issue 1015), set by whoever lays the document out, since the DOM knows the mode.
Rejected: carrying it in the styled tree, a StyleOutput contract change for a flag only Layout reads.
The percentage height calculation quirk's walk up the ancestors is done on the way down (`ContainingBlock.quirkHeight`), and treats any height definite for percentages (a stretched flex item's) as "not auto", as browsers do.
