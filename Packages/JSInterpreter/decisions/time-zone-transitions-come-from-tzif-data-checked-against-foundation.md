# Time zone transitions come from TZif data checked against Foundation's offsets

`getTimeZoneTransition` takes its candidates from the transition times in the zone's TZif data, which Foundation hands out as `NSTimeZone.data`, and past the last of them from `nextDaylightSavingTimeTransition(after:)`, which follows the zone's rules into the future.
A candidate counts only where `offsetNanoseconds(at:)`, Foundation's `secondsFromGMT`, changes, so the offsets stay Foundation's alone and a listed change of name or rules with the same offset is skipped.
A previous transition past the last listed one is searched from 400 days back, since a zone with rules changes at least twice a year.
Rejected: bisecting Foundation's offsets over fixed windows, which misses two transitions inside one window and cannot tell where the last transition is.
Rejected: our own reading of the TZif footer's POSIX rule, a second implementation of what Foundation already computes.
