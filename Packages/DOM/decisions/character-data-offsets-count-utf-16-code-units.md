# Character data offsets count UTF-16 code units

Chosen: `substringData`, `insertData`, `deleteData`, `replaceData`, `splitText`, and `dataLength(of:)` count in UTF-16 code units, as scripts do, and take `Int`s: an offset that is negative or past the end throws `indexSize`, and a count that is negative or runs past the end stops at the end.
Converting a JavaScript number to `unsigned long` (wrapping modulo 2^32) is the bindings' job.
Each operation builds the new data as UTF-16 and stores it as a `String` through `setData`, so it is recorded like any other change to character data.

Cost: data is stored as a `String`, which cannot hold a lone surrogate, so an offset that splits a surrogate pair leaves U+FFFD where the half was.
`CharacterData-surrogates.html` fails for that reason and is not ported.
Storing data as UTF-16 arrays would fix it at the price of converting at every read by style, layout, and serialization; not worth it until a page needs it.

`splitText` makes a `Text` node even when splitting a CDATA section, as the standard says.
