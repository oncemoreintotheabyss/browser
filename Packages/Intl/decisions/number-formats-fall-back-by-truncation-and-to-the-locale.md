# Number formats fall back by truncation and to the locale's latn data

`number-formats.txt` keeps a locale's line only where it differs from the line of the locale less its last subtag (`und` for a language alone), and `LocaleNumberFormat.of` looks a locale up the same way: the locale, each shorter prefix, then `und`.
CLDR's JSON is already resolved, so dropping the lines a truncation lookup would find anyway loses nothing, and the file stays small.
Rejected: CLDR's `parentLocales` chain (such as `en-AU` to `en-001`), which would need a second table and gives the same answers once the data is resolved.
A locale with a region and no script whose likely script differs from its language's (`zh-TW`, `zh-HK`) first walks the locale with that script added (`zh-hant-tw`, `zh-hant`), then its own prefixes, so it finds the data of the script it is written in rather than its language's.
Rejected: maximizing every locale, which would walk `en-latn-us` and `en-latn`, locales CLDR's data does not have, for no different answer.
A numbering system the locale has no symbols for takes the locale's own `latn` data, as ICU does, rather than the root's data for that system.
