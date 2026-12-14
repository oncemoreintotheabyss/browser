# Date's local time is Foundation's `TimeZone`, asked one instant at a time

LocalTime asks `secondsFromGMT(for:)` at the instant.
UTC of a local time tries the offsets a day before and a day after and keeps the instants that map back to it: the earliest when there are two (clocks fall back), and the offset from before the transition when there is none (clocks spring forward), as ECMA-262 asks.
Two transitions closer than a day apart would defeat this, but the system's time zone data has none: sampling every zone's offset every two hours from 1900 to 2033 finds no two changes within three days of each other, so walking `nextDaylightSavingTimeTransition(after:)` was rejected as code no data can test.
Rejected: a table of transitions (Foundation already has one), and the `TZ` environment variable in tests (process-wide, so it races between parallel tests); tests set `timeZone` instead.
