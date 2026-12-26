# Time zone identifiers come from CLDR's BCP 47 data with IANA's 2024b Links

`TimeZoneIdentifiers` takes each time zone of CLDR's `bcp47/timezone.json` as one primary identifier, its `_iana` name or else its first alias, with its other aliases as Links to it.
This is ECMA-402's rule that a Link across a country's border stays a zone of its own, since CLDR keeps one entry per region.
The `utc` and `gmt` entries are one zone, `UTC`, as AvailableNamedTimeZoneIdentifiers says, and `Etc/Unknown` is left out.
`CST6CDT`, `EST5EDT`, `MST7MDT`, and `PST8PDT`, which IANA's 2024b release made Links to Chicago, New York, Denver, and Los Angeles, are Links to those zones here though CLDR 49 still has them as zones of their own; test262 expects IANA's.
Rejected: Foundation's `TimeZone`, which accepts abbreviations such as `PST` and does not say which names are Links.
Rejected: the system's `tzdata.zi`, which macOS has and iOS does not, and whose Links cross countries' borders.
