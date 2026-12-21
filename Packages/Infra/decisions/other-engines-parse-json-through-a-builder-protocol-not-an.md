# Other engines parse JSON through a builder protocol, not an intermediate InfraValue

Chosen: the JSON text parser is generic over a `JSONValueBuilder`, whose methods make primitives, and begin, fill, and end lists and maps, in source order (#1819).
`InfraValue` is one builder; JSInterpreter's `JSON.parse` is another, making heap values straight from the text (#1820).
The protocol allows noncopyable builders, since JSInterpreter's runtime is noncopyable, and the builder is passed `inout` rather than held by the parser.
Each primitive comes with its source range, which `JSON.parse`'s reviver records need, and strings come as code units, so lone surrogates survive for an engine.
Failures carry a message and a code unit position, which `JSON.parse`'s SyntaxError reports; the messages are the ones JSInterpreter's parser gave.
`endList(_:)` may throw, for an engine whose arrays have a maximum length; nothing else does yet.
The parser takes the nesting limit from its caller, and keeps the lists and maps it is inside on a stack of its own rather than recursing, so a builder's lists and maps wait there between calls.
Rejected: parsing to `InfraValue` and converting, which loses lone surrogates and source ranges and builds every value twice.
Rejected: a closure per kind of value, which cannot capture a noncopyable runtime `inout`.
