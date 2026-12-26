# The clock separators come from CLDR's duration unit patterns

ECMA-402's [[DigitalFormat]] (the hour-minute and minute-second separators and whether hours have two digits) is read from CLDR's `durationUnit` patterns `hm` and `ms` in `units.json`, such as `h:mm` and `m:ss`.
Hours have two digits where the `hm` pattern starts with `hh`.
Rejected: the `timeSeparator` number symbol, which is per numbering system but says nothing of two-digit hours.
The data is per locale only, so every numbering system takes the locale's separators.
