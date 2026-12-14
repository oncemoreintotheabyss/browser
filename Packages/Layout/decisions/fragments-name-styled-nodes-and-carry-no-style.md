# Fragments name styled nodes and carry no style

A fragment has geometry and a `StyledNodeID`.
Colors, border styles, fonts, and everything else Paint needs are read from the styled tree.
Rejected: copying resolved colors and border styles into fragments.
It would make Layout's output depend on properties Layout does not use, and make every fragment bigger.
The cost is that Paint needs both trees, which it has.
