# Temporal is built in Swift in Builtins/Temporal, the ISO 8601 calendar first

Temporal (#344) is the largest folder of test262's built-ins, and every type in it is a built-in of the same shape as the others here: internal slots in `InternalSlotKind`, a prototype intrinsic, and static `HostFunction`s, in `Sources/JSInterpreter/Builtins/Temporal/`, one concept per file.
It arrives one type at a time, in the order of #848 to #854: Duration first, since it needs no calendar or time zone until `relativeTo`, then the plain types, Instant, and ZonedDateTime.
The ISO 8601 calendar is computed here, with the specification's own arithmetic (days in month, balancing, epoch days), because test262's `built-ins/Temporal` uses only it and Foundation's Gregorian calendar differs for proleptic years and the year range.
Other calendars and time zone rules come from Foundation (`Calendar` and `TimeZone`) when `intl402` and ZonedDateTime need them, behind the same records.
Rejected: a JSTemporal package of its own, before there is a second user of the algorithms outside the interpreter; the operations call back into script (property bags, options) at every step, so they need the runtime.
Rejected: self-hosting Temporal in JavaScript, as for every other built-in (see built-ins-are-written-in-swift-not-self-hosted-in.md).
