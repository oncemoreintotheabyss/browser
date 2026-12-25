# Locale info gives the root collations and every numbering system a locale has

CollationsOfLocale lists what Intl.Collator supports for the locale, and `Collator.localeData` lists the same, so every locale gives the root collations, `emoji` and `eor`, as `und` does.
Rejected: CLDR's per-language collation types, which cldr-json does not carry and which would promise collations nothing implements.
NumberingSystemsOfLocale gives the locale's default and native numbering systems from CLDR, as test262 checks (`ar` has `latn` then `arab`), where the latest draft gives only the default.
Rejected: Foundation's `Locale.availableNumberingSystems`, which follows the operating system's ICU rather than the pinned CLDR.
Time zones come from the BCP 47 time zone data, whose names begin with their region, by IANA name where CLDR's own name is an older alias.
