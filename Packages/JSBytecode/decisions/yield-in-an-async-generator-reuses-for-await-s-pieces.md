# `yield*` in an async generator reuses `for await`'s pieces

`asyncDelegateStep` calls `next`, `throw`, or `return` and stops before the Await; the result is awaited and read with `iteratorResultValue`, its value yielded with the ordinary async `yield`, and a missing `throw` closes the inner iterator with `for await`'s close before `throwTypeError`.
A `return(v)` resumption's value is awaited under a handler that turns a rejection into a `throw` resumption (AsyncGeneratorUnwrapYieldResumption).
Rejected: an async mode for `delegateStep`, which would have to await inside one instruction.
