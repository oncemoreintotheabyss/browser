# sibling-index() and sibling-count() are parsed again per element

A declaration that calls `sibling-index()` or `sibling-count()` (CSS Values 5, tree counting) does not parse while the stylesheet is read; it parses with a placeholder of 1, so it is kept as an `UnparsedValue`, and it is parsed again when each element is computed, with the element's index and count in the task-local `TreeCounting.current`, as `currentcolor` inside a function is.
The functions then read as plain numbers, so the calculation tree and the evaluator know nothing of them.
When any rule uses them (`RuleSet.usesTreeCounting`, in a value or a custom property), the style cache is off for the document, since siblings with the same parent and rules may then differ; an element's place is only counted then, or when its `style` attribute uses them.
A pseudo-element counts as its originating element.
Rejected: a `CalculationNode` case resolved by the evaluator, which would make every consumer of the tree handle an element-dependent leaf.
Rejected: a cache key with the element's index in it, which would split the cache for every element of a document that uses the functions anywhere.
