# Uncarried values with no typed form are kept as written once they match

An uncarried property whose grammar has no specified value here yet (`cue-before`) is matched against its grammar and its component values are kept as written, as `SpecifiedValue.matched`.
Nothing computes an uncarried property, so a typed value would have no reader; the `StyleOutput` change that gives the property a place also gives it a typed value.
Typed values are still used where one exists (`page` is a name, the timelines' insets lengths).
Accepting any value was rejected: an invalid declaration must be dropped, so that the cascade falls back to an earlier valid one and `@supports` answers right.
