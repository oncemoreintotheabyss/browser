# An async generator's request queue lives in its internal slots, after the frame's

A request is three values (how it resumes, the value, its promise) appended past the `GeneratorSlot`s of an `asyncGenerator` object, so the queue is traced with the generator and needs no object of its own.
`await` suspends the generator's frame and leaves it executing; `yield` completes the oldest request and goes on without suspending when another is waiting.
A `yield`'s iterator result is made in the generator's realm, which is AsyncGeneratorYield's previous context's: the await before every `yield` resumes the generator through closures of its realm.
When the body ends, the requests are completed in the realm of the context that resumed the generator, as AsyncGeneratorStart does once it takes the generator's context off the stack; `finishAsyncGenerator` marks that realm as a built-in call does, since the frame is still on the stack (#1305).
Rejected: a queue as a script-invisible array object, one more allocation per generator for nothing the slots cannot hold.
