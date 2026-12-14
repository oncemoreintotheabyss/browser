# An async generator's request queue lives in its internal slots, after the frame's

A request is three values (how it resumes, the value, its promise) appended past the `GeneratorSlot`s of an `asyncGenerator` object, so the queue is traced with the generator and needs no object of its own.
`await` suspends the generator's frame and leaves it executing; `yield` completes the oldest request and goes on without suspending when another is waiting.
A request's iterator result is made in the generator's realm, not the caller's as AsyncGeneratorYield asks.
Rejected: a queue as a script-invisible array object, one more allocation per generator for nothing the slots cannot hold.
