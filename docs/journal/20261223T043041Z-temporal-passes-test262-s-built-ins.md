# Temporal passes test262's built-ins

Every run in test262's `built-ins/Temporal` now passes in JSInterpreter, 9,252 of them.
Tonight's pieces were PlainYearMonth and PlainMonthDay (#2338, +1,428 runs), Temporal.Now's plain functions (#2339, +64), and ZonedDateTime in three steps (#2343, #2346, and this one: +1,330, +832, and +130).

Temporal is written in Swift over the specification's own arithmetic: Int128 nanoseconds for exact times, the ISO 8601 calendar computed here, and no calendar slot while it is the only calendar.
Time zones are UTC and offsets computed here, and named zones from Foundation's `TimeZone`, asked only for a zone's offset at an instant; the possible instants of a wall-clock time and the transitions are worked out from those offsets.

What is left is outside `built-ins`: the other calendars and named time zones in `intl402/Temporal`, which needs Intl first, and the transitions of named zones (#2347).
