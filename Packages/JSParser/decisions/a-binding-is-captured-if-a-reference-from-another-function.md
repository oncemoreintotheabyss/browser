# A binding is `captured` if a reference from another function boundary uses it, or a direct `eval` can see it

That is the compiler's question (register or environment); the analysis does not distinguish the two causes.
Rejected: a separate `visibleToEval` flag no consumer has asked for.
