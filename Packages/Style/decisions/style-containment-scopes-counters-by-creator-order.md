# Style containment scopes counters by creator order

CSS Containment 2, section 3.4 (`StyleContainment`): inside an element with style containment and a principal box, an increment or set of a counter created outside it (the element itself counts as outside, its pseudo-elements as inside) instantiates a new counter at 0, not reversed, instead.
"Outside" is a creator number at most the element's, since creators are numbered in tree order.
Reading a counter still crosses the boundary, as the spec's example and web-platform-tests' `counter-scoping-005` show (`0.1`).
The quote depth is saved on entering and restored after `::after`.
Rejected: hiding outer counters from `counter()` inside, which `counter-scoping-*` contradict.
