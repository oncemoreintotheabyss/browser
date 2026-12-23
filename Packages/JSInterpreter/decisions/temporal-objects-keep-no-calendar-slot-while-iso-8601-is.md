# Temporal objects keep no calendar slot while ISO 8601 is the only calendar

Without ECMA-402, CanonicalizeCalendar accepts only "iso8601", so every PlainDate and PlainDateTime has that calendar.
Their internal slots hold only the ISO fields, and `calendarId`, CalendarEquals, and the calendar annotations assume "iso8601".
Every calendar identifier still goes through `canonicalizeCalendar`, which throws the RangeError the specification asks for any other calendar.
Rejected: a calendar slot that can only hold one value, which every operation would carry and none could use.
When Intl brings Foundation's calendars (#442), the slot comes with them, and the calendar operations (`CalendarFields.swift`, `ISODateArithmetic.swift`) dispatch on it.
