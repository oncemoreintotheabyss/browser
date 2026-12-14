# Iterator helpers are Swift step functions, not suspended closures

The specification writes each helper as an abstract closure that yields; here an Iterator Helper keeps its [[UnderlyingIterator]], callback or count, counter, [[GeneratorState]], and flatMap's inner iterator in internal slots (`IteratorHelperRecord`), and `next` runs the helper's step from those slots to its next value.
Rejected: running the helpers on the generator machinery, which suspends bytecode frames, not Swift code.
