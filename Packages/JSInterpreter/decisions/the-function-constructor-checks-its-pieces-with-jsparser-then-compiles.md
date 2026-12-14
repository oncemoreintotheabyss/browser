# The Function constructor checks its pieces with JSParser, then compiles a Script

CreateDynamicFunction builds the specification's source text, then parses `(function (params\n) {})` and `(function () {\nbody\n})` on their own: each must be exactly one parenthesized function expression, so neither piece can close the function early or open a comment the other closes.
The whole text is then compiled as `(source)` and run with `runNested`, which keeps the step count, in the running realm's global scope.
Rejected: a parse mode for bare parameter lists and function bodies in JSParser (a change to another package for what two extra parses settle).
Generator functions made from strings wait for %GeneratorFunction%.
