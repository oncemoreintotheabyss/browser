# `yield*` is a loop of two instructions

`delegateStep` calls the inner iterator's `next`, `throw`, or `return` with what the generator was resumed with, and `yieldDelegate` suspends handing back the inner result object itself, as GeneratorYield does for a sync generator; a return that finishes the inner iterator returns through the control stack, so `finally` blocks run.
Rejected: building `yield*` from `getProperty`, `call`, and jumps (about thirty instructions per site, and GetMethod's and IteratorComplete's checks spelled out in bytecode).
