# Currency names keep only the lines a lookup needs

`currency-symbols.txt`, `currency-names.txt`, and `currency-unit-patterns.txt` hold one field per line, and keep a line only where the lookup, walking the locale's prefixes and then `und` and then falling back from field to field as CLDR does, would not find the locale's own value without it.
`script/generate-locale-data` decides the lines by running that lookup over the lines kept so far, shorter locales first, so a field a locale lacks but its truncated parent has (`zh-Hant` lacking `zh`'s symbol) still gets a line.
Rejected: one line per locale and currency with every field, which is several times the size, since most names repeat the parent's.
Symbols and names are separate files, read the first time each is used, so formatting with a symbol never reads the names, which are most of the data.
