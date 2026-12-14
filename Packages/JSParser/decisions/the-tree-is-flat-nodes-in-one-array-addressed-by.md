# The tree is flat: nodes in one array, addressed by index

`JSNodeKind` is an enum whose payloads are plain bytes, so a tree is four arrays, building it allocates nothing per node, walking it costs no retain or release, and it is `Sendable` for free.
Rewriting an expression as a pattern is an assignment to one element.
Rejected: an indirect enum (one heap box and reference count per node; the plan's Risks section warns about exactly this, and a large script has millions of nodes); classes (the same, plus identity nobody needs); untyped nodes with numbered operand slots (compact, but the compiler would have to know what slot 2 of each kind means).
