# Strings: flat UTF-16, an atom table for keys, Latin-1 and ropes later

Chosen: a string cell holds its UTF-16 code units in a flat array, so lone surrogates need no special case and `length`, indexing, and `charCodeAt` are what the spec says they are.
Property keys that are strings are atoms: string cells entered in the heap's atom table, so comparing two keys is comparing two indices.
The atom table is weak: an atom no live cell refers to is dropped when it is swept.
Converting from a Swift `String` takes its UTF-16 view; converting to one repairs lone surrogates to U+FFFD, and says so in its name.

Not measured: the representation follows from the spec's UTF-16 semantics, and the costs would be Swift's own array operations.
Storing Latin-1 strings in one byte per unit and building concatenations as ropes are storage-private changes for later, behind the same API, when profiles of real pages say they matter.
Add them to the benchmark first.

Rejected: Swift `String` as the storage.
It is UTF-8 and cannot hold a lone surrogate, and its indexing is not by code unit.
