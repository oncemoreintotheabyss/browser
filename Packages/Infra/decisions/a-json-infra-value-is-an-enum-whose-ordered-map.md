# A JSON Infra value is an enum whose ordered map keeps its entries in an array

Chosen: `InfraValue`, an enum with `boolean`, `list`, `null`, `number` (a `Double`), `orderedMap`, and `string` cases, the six kinds JSON gives.
An ordered map is `InfraValue.OrderedMap`, an array of key and value entries, so the order a map was built in is the order it is read and serialized in.
Its keys, its lookups, and `==` on strings compare code points, as Infra's "is" does (`isIdentical(to:)`), not by Swift's canonical equivalence.
A string is a `String`, so an escaped lone surrogate parses to U+FFFD, as code unit substrings do.
Rejected: `[String: InfraValue]`, which loses the order and matches keys by canonical equivalence.
Rejected: `JSONValue`, which ConformanceRunner already exports, and a bare `OrderedMap`, which another package could export too; the map is nested in `InfraValue` instead.
Rejected: a third-party ordered dictionary, since Infra depends on nothing.
Nesting deeper than 512 lists and maps fails to parse rather than overflow the stack: the parser recurses, and 1,000 levels overflowed a test thread's 512 KB stack in a debug build.
JSInterpreter's `JSON.parse` allows 2,000 on its own deeper stack, so when it moves onto this parser (#1820) the limit becomes the caller's.
