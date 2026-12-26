# Non-ISO calendars reckon by Foundation's months

`CalendarSystem` asks Foundation for two things only: the first day of a year, from its era and year, and each month's length and number, stepping from that day.
Everything else (the arithmetic year, ordinal months, month codes, leap years, eras, adding, and differences) is worked out from that list of months, by the Intl era and monthCode proposal's algorithms.
Rejected: Foundation's `range(of: .month, in: .year)`, which gives 12 for a Chinese year with a leap month and 13 for every Hebrew year, and its month arithmetic, whose leap-month rules are not the proposal's.
Rejected: our own lunisolar and Hijri algorithms, a second implementation of what Foundation's ICU already computes; the Gregorian-based calendars (`gregory`, `japanese`, `buddhist`, `roc`) are the exception, since they are the ISO calendar with another year count.
The Coptic and Ethiopic calendars are the other exception: Foundation gives a fixed wrong date for any day before the Julian Day epoch (4714 BCE), where Ethiopic Amete Alem's year 0 and the Ethiopic calendar's at Temporal's limits fall, so `CopticCalendarYears` reckons all three by Calendrical Calculations' arithmetic, each with its own year offset from the Coptic count.
A year's arithmetic number is checked against the first days of it and the next, so a Foundation year field that is off near a year's edge, or at Temporal's extreme dates, does not move a date into the wrong year.
The Japanese eras from Meiji on are a table of their first days, Meiji's taken as 1873-01-01 as the proposal says.
Arithmetic years beyond ±300,000 are treated as outside Temporal's range without asking Foundation.
A month and day without a year searches the years from 1900 to 2035 as the proposal describes, and the longest a month gets is taken over those years, worked out once per calendar.
