# Date and time patterns and fields are Foundation's

`DateTimeFormat` asks Foundation for the locale's pattern: `DateFormatter.dateFormat(fromTemplate:options:locale:)` for a skeleton of the components, which is ICU's best match among CLDR's available formats, and a `DateFormatter`'s `dateFormat` for the date and time styles.
It then writes each field of the pattern on its own with a `DateFormatter` set to that field alone, so `formatToParts` gets each field's text and type, and `format` is the parts joined.
Rejected: CLDR's available formats and calendar data generated into resources with our own skeleton matcher, which would be a second implementation of what ICU in the system already does, for every calendar.
Rejected: formatting the whole pattern at once for `format`, which would be a second path that could disagree with `formatToParts`.
The locale is given to Foundation as `locale@calendar=...;numbers=...`, since Foundation drops a `nu` value of `latn` from a Unicode extension.
The Gregorian calendar is made proleptic with `gregorianStartDate` set to the distant past, as ECMA-402 requires.
Known limit: with both a date style and a time style, the glue between them is Foundation's, which in English is `{date} 'at' {time}` for every length, where CLDR's standard `dateTimeFormat` for medium and short is `{1}, {0}`.
Known limit: Foundation writes a `UTC` time zone's long name as `GMT+00:00` rather than `Coordinated Universal Time`.
