# BestFitMatcher is LookupMatcher

ECMA-402 lets an implementation choose its best fit algorithm, and requires only that its result be at least as good as LookupMatcher's.
`resolveLocale` uses LookupMatcher for `"best fit"` too, so the two always agree.
Rejected: a matcher on CLDR's language matching data (distances between locales), which needs more data and makes results harder to predict, for what test262 does not check.
Rejected: Foundation's `Locale.preferredLanguages` matching, which answers only for the system's own preferences.
