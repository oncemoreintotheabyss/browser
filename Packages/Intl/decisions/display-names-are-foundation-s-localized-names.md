# Display names are Foundation's localized names

Languages, regions, scripts, and calendars are named by `Locale`'s `localizedString` methods, which read the system's CLDR data through ICU; currencies by the package's own CLDR currency names, the same ones the currency style writes.
Rejected: generating CLDR's `languages.json`, `territories.json`, and `scripts.json` for every locale, several megabytes of data the system already ships.
Foundation gives only the standard long names, so `languageDisplay: "dialect"` names a language as `"standard"` does (`English (United Kingdom)` rather than `British English`), and the `short` and `narrow` styles name languages, regions, scripts, and calendars as `long` does.
For currencies, `short` gives the symbol and `narrow` the narrow symbol, as ICU does.
A name Foundation does not have is nil, and the JavaScript side's `fallback` decides between the code and undefined.
Date and time fields have no names yet: Foundation has none, and they need CLDR's `dateFields.json` display names generated.
