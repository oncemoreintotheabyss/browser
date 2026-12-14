# A generator suspends its whole frame, and `yield` compiles its own resumption

A generator function's code is an ordinary function's, with `generatorStart` after its declaration instantiation (so parameters are evaluated by the call, as EvaluateGeneratorBody requires) and `yield` wherever the source has it.
`yield` names two registers that receive what a resumption sends and how; the code after it rethrows for `throw()` and returns through the control stack for `return()`, so `finally` blocks run with no special case in the interpreter.
Rejected: transforming generator bodies into state machines (a different compiler for the same statements), and resuming `return()` inside the interpreter (it would have to know about `finally`).
