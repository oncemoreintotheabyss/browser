# `for await` splits each step around an ordinary `await`

`iteratorNext` calls `next`, `await` suspends, and `iteratorResultValue` checks the result; closing is `asyncIteratorReturn`, `await`, and `throwIfNotObject`, and after a throw that sequence sits in a handler of its own that drops what it throws, so the loop rethrows the original.
An instruction cannot suspend partway, so `iteratorStep` and `iteratorClose` could not just take an async flag.
Rejected: building the steps from `getProperty` and `call` (GetMethod's checks spelled out in bytecode at every exit).
