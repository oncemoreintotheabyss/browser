# Internal slots of built-ins are opaque values in a side map

[[BooleanData]], [[StringData]], [[ErrorData]], [[MapData]], [[WeakRefTarget]], and the rest are one `InternalSlots` per object, in a dictionary keyed by the object's row like host data, freed when the object is swept.
The heap traces them but does not know what they mean: the interpreter numbers the kinds.
Weakness is the heap's, since only the collector can see it: ephemerons are marked in rounds after everything else (an entry's value is marked once its key is, until a round marks nothing), then entries with dead keys are removed and FinalizationRegistry cells with dead targets move their held values to `finalized` for the interpreter to clean up.
Rejected: internal slots as properties under symbols no script can name (the interpreter's stopgap for generators and iterators), since `Reflect.ownKeys` and `Object.getOwnPropertySymbols` would show them, and weakness cannot be expressed that way; a field in every object row (most objects have no internal slots, and the row is already 73 bytes); and a heap type per built-in (the heap would grow with the library).
