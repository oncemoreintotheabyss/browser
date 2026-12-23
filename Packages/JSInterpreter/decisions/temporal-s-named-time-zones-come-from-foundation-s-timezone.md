# Temporal's named time zones come from Foundation's TimeZone

ZonedDateTime and the time zone operations (`TemporalTimeZone`, `TimeZoneResolution.swift`) ask Foundation's `TimeZone` for the IANA database: which names exist (`knownTimeZoneIdentifiers`) and a zone's UTC offset at an exact time (`secondsFromGMT(for:)`).
UTC and offset zones such as "+05:30" are computed here and never reach Foundation.
GetPossibleEpochNanoseconds tries the offsets a day before, at, and a day after the wall-clock time, keeping each that maps back to it, which finds both times of an overlap and none in a gap as long as a zone's offset changes at most once in two days.
A transition is found by bisecting to the second between two exact times with different offsets, since Foundation answers only `nextDaylightSavingTimeTransition`, which misses changes of standard time.
Rejected: shipping and parsing a copy of the tz database, which duplicates what the system keeps current; the root AGENT.md asks for Apple frameworks for everything that is not the engine itself.
Rejected: ICU's time zone API directly, which Foundation already wraps.
Known limit: Foundation keeps offsets to the second, so a zone's sub-second history is lost, and identifiers are matched without regard to case but not canonicalized across links ("Asia/Calcutta" and "Asia/Kolkata" are different zones to TimeZoneEquals).
