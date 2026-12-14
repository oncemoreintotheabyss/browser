# Iterator closing on exceptions is a handler around the body

`for-of` and array patterns put an exception handler around the code that runs while the iterator is open; it closes the iterator and rethrows.
`break`, `continue` to an outer loop, and `return` close it on their way out through the control stack.
The interpreter marks a record done before calling `return`, so a `return` that throws is never called twice.
