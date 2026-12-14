# Cover grammars are parsed as expressions and rewritten in place

`{ a = 1 }` and `[...a,]` are each valid only on one side of the reinterpretation, so the parser carries two pending error offsets (`JSCoverState`) from the literal up to the place that decides: `=`, `=>`, `in`, `of`, or the end of the expression.
An operator applied to the literal decides too.
Rejected: parsing twice (once as expression, once as pattern) with backtracking, which is quadratic on nested patterns.
