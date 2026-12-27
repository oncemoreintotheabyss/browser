# Intl

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The algorithms of ECMA-402, the ECMAScript Internationalization API, as plain Swift values with no dependency on the JavaScript engine.
JSInterpreter depends on this package and makes the `Intl` objects; this package never sees a JavaScript value.

What exists:

- `LanguageTag`: a Unicode BCP 47 locale identifier, parsed by UTS 35's `unicode_locale_id` grammar with ECMA-402's IsStructurallyValidLanguageTag, and its canonical form (CanonicalizeUnicodeLocaleId), with aliases replaced from CLDR's data as UTS 35's Annex C says.
- CLDR's cardinal and ordinal plural rules and PluralRuleSelect, for `Intl.PluralRules`.
- Adding and removing likely subtags, for `Intl.Locale`'s `maximize` and `minimize`.
- FormatNumericToString with its digit options and rounding modes, for `Intl.PluralRules` and later `Intl.NumberFormat`.
- Locale negotiation (`AvailableLocales`): BestAvailableLocale, LookupMatcher (which BestFitMatcher is too), ResolveLocale, and LookupSupportedLocales, over Foundation's available locales with the host's current locale as DefaultLocale.
- Locale info (`LocaleInfo`), for `Intl.Locale`'s `get` methods: calendars, collations, hour cycles, numbering systems, time zones, text direction, and week info.
- The value lists of `Intl.supportedValuesOf` (`SupportedValues`) and each numbering system's digits (`NumberingSystems`).
- The calendars other than ISO 8601 that Temporal reckons in (`CalendarSystem`), by the Intl era and monthCode proposal: their dates, eras, and month codes, adding and differencing dates, and a month and day's reference date, over Foundation's calendars.

- PartitionNumberPattern for Intl.NumberFormat's decimal and percent styles: each locale's CLDR number symbols, minimum grouping digits, and decimal and percent patterns (`LocaleNumberFormat`), patterns parsed (`NumberPattern`), and digits grouped by `useGrouping` (`NumberGrouping`).
- The currency style: ISO 4217's minor units (`currencyDigits(_:)`), each locale's standard and accounting currency patterns, currency spacing, and unit patterns (`LocaleCurrencyFormat`), and its currency symbols, narrow symbols, and names (`CurrencyNames`).
- The unit style (`UnitWriter`), over CLDR's unit patterns, and the scientific, engineering, and compact notations (`NotatedNumber`, ComputeExponent), over CLDR's compact decimal patterns.
- PartitionNumberRangePattern, FormatApproximately, and CollapseNumberRange (`NumberRangeCollapse`, `RangeEnd`), for Intl.NumberFormat's `formatRange`, over CLDR's range patterns.
- PartitionDurationFormatPattern for Intl.DurationFormat (`DurationFormat`, `DurationUnitWriter`), GetDurationUnitOptions' choice of each unit's style (`DurationUnit`), and the locale's clock (`ClockPattern`), over CLDR's duration unit patterns.

- CompareStrings for Intl.Collator (`Collator`), over Foundation's locale-aware comparison, with the collator's locale data.
- CreatePartsFromList for Intl.ListFormat (`ListFormat`), over CLDR's list patterns.
- Intl.Segmenter's grapheme, word, and sentence segmentation (`Segmenter`), over Swift's grapheme breaking and Core Foundation's string tokenizer.
- Intl.DisplayNames' names (`DisplayNames`) of languages, regions, scripts, and calendars, over Foundation's, and of currencies, over CLDR's; and CanonicalCodeForDisplayNames.
- PartitionRelativeTimePattern for Intl.RelativeTimeFormat (`RelativeTimeFormat`), over CLDR's relative time patterns, PartitionNumberPattern, and the plural rules.
- Intl.DateTimeFormat's pattern and FormatDateTimePattern (`DateTimeFormat`), over Foundation's date formats, and PartitionDateTimeRangePattern (`DateTimeFormatRange`, `DateTimeRangePatterns`, `IntervalSkeleton`), over CLDR's Gregorian interval formats.

Not yet: CLDR's compact currency patterns, and calendars other than the Gregorian.

## Data

`script/generate-locale-data` writes `Sources/Intl/Resources/` from CLDR's JSON release, pinned in the script: the alias rules, likely subtags, and the BCP 47 data's aliases of extension values, one rule per line in lowercase.
The files are committed; run the script only to move to another CLDR version.
`AliasData.standard` reads them once.
`plural-rules.txt` holds each locale's plural rules, `type locale category condition`, without CLDR's samples; `PluralRuleData.standard` reads it once and stops on a condition it cannot parse.
`calendar-preferences.txt`, `hour-cycles.txt`, `week-data.txt`, `script-directions.txt`, `time-zones.txt`, and `numbering-systems.txt` hold the locale info, keyed by region, language-region, script, or locale; `LocaleInfoData.standard` reads them once.
`time-zone-identifiers.txt` holds each time zone's primary identifier and then the names that are Links to it, one zone per line.
`numbering-systems.txt` takes each available locale's own `numbers.json`, so the script fetches several hundred files.
`numbering-system-digits.txt` and `currencies.txt` hold CLDR's numeric numbering systems and ISO 4217 codes.
`number-formats.txt` holds each locale's number symbols and standard patterns per numbering system, keeping only the lines that differ from the locale less its last subtag's; `NumberFormatData.standard` reads it once.
Its fields are split at ASCII spaces, so the script stops if a symbol or pattern has one; CLDR's spaces inside them are no-break spaces.
`currency-formats.txt` holds the currency patterns the same way.
`currency-symbols.txt`, `currency-names.txt`, and `currency-unit-patterns.txt` hold one field per line, its value the rest of the line, spaces and all, keeping only the lines the lookup needs.
`list-patterns.txt` holds each locale's list patterns the same way, keyed by the type and style (`or-short`) and the field (`start`, `middle`, `end`, `2`); `ListPatternData.standard` reads it once.
`relative-time-patterns.txt` holds each locale's relative time patterns the same way, keyed by the unit and style (`day-short`) and the field: a value with a phrase of its own (`-1`), or a direction and plural category (`past-one`).
`unit-patterns.txt` holds each locale's unit patterns the same way, keyed by the width and unit (`short meter`) and the field: a plural category, `per` for the pattern of a quantity per one of the unit, or, for the unit `per`, `compound`.
`compact-patterns.txt` holds each locale's compact decimal patterns the same way, keyed by the numbering system and style (`latn-short`) and the field, a power of ten and plural category (`1000-one`).
`range-patterns.txt` holds each locale's range pattern per numbering system, `locale system pattern`, the pattern the rest of the line; `duration-patterns.txt` holds each locale's clock patterns, `locale hm ms`; both keep only the lines a lookup needs.
`interval-formats.txt` holds each locale's Gregorian interval formats, `locale skeleton field pattern`, the field the greatest difference's letter, and the fallback as `locale fallback - pattern`, keeping only the lines a lookup needs; `IntervalFormatData` merges a locale's fallback chain.
The script fetches each locale's files on several threads at a time.
`currency-digits.txt` comes from ISO 4217's list one, which is not versioned; its header names the list's date.

## Contract

- `LanguageTag(parsing:)` returns nil for a string that is not a structurally valid language tag, where ECMA-402 throws a RangeError.
  Its parts are `identifier` (`LanguageIdentifier`: language, script, region, variants), `unicodeExtension` (`UnicodeExtension`: attributes and `UnicodeKeyword`s), `transformedExtension` (`TransformedExtension`: an optional `LanguageIdentifier` and `TransformedField`s), `otherExtensions` (`OtherExtension`), and `privateUse`.
- Every subtag is stored in lowercase; `description` writes canonical case (a titlecase script, an uppercase region).
- `canonicalSyntax` puts variants, attributes, keywords, and fields in order, drops repeated attributes and keys, and leaves out a keyword's value of `true`.
- `canonicalized` is CanonicalizeUnicodeLocaleId: the language identifier's aliases (languageAlias, scriptAlias, territoryAlias with likely subtags choosing among a split region's replacements, variantAlias), a transformed extension's language and field values, and a Unicode extension's values (the BCP 47 data, and subdivisionAlias for `rg` and `sd`), then `canonicalSyntax`.
- `AvailableLocales.system` holds Foundation's locales, canonicalized and without extensions, and `defaultLocale`; `AvailableLocales(_:defaultLocale:)` makes another set, for tests.
  `bestAvailableLocale(_:)`, `lookupMatcher(_:)` (a `LocaleMatch`), `lookupSupportedLocales(_:)`, and `resolveLocale(_:options:relevantExtensionKeys:localeData:)` (a `ResolvedLocale`) take requested locales already canonicalized by CanonicalizeLocaleList.
  A service's locale data is a function from a locale and a key to the values it supports, default first; nil, or an empty list, is a default of null.
  An option given as nil is null, as Intl.DateTimeFormat's `hour12` makes [[hc]].
- `LanguageIdentifier.addingLikelySubtags` and `removingLikelySubtags` are UTS 35's Add Likely Subtags and Remove Likely Subtags (favoring the region), keeping the variants; an identifier with no likely subtags comes back unchanged.
- `LocaleInfo`'s functions take a canonical tag: `calendars(of:)`, `collations(of:)`, `hourCycles(of:)`, `numberingSystems(of:)`, `timeZones(of:)` (nil without a region subtag), `textDirection(of:)` (nil where unknown), and `weekInfo(of:)` (a `WeekInfo`, days 1 for Monday to 7 for Sunday).
  The tag's `ca`, `co`, `hc`, `nu`, and `fw` keywords replace the data, and its `rg` and `sd` keywords choose the region as RegionPreference says.
- `SupportedValues` lists `calendars`, `collations`, `currencies`, `numberingSystems`, and `units`, each sorted; time zones are JSInterpreter's, from Temporal's.
- `TimeZoneIdentifiers.available(_:)` is GetAvailableNamedTimeZoneIdentifier: a name matched whatever its case gives an `AvailableTimeZone`, its `identifier` in IANA's case and its zone's `primaryIdentifier`, or nil for a name that is not IANA's (an abbreviation such as `PST`); `primaryIdentifiers` is AvailablePrimaryTimeZoneIdentifiers, sorted.
  `NumberingSystems.digits(of:)` gives a numbering system's ten digits, from `numbering-system-digits.txt`, or nil for an algorithmic one.
- `CalendarSystem(_:)` takes a canonical calendar name other than `iso8601` (`CalendarSystem.aliases` maps the two aliases); days are counted since 1970-01-01, years are arithmetic years, and months are ordinal, with `MonthCode`s beside them.
  `date(epochDays:)` is CalendarISOToDate (a `CalendarDate`), `epochDays(year:month:day:)` CalendarIntegersToISO, `epochDays(year:month:monthCode:day:overflow:)` NonISOCalendarDateToISO, `referenceEpochDays` NonISOMonthDayToISOReferenceDate, `adding(_:to:overflow:)` NonISODateAdd without its ISO limits, and `difference(from:to:largestUnit:)` NonISODateUntil; each nil where the proposal throws a RangeError.
  The era and month code operations (`canonicalEra`, `arithmeticYear(era:eraYear:)`, `isValidMonthCode`, `yearContains`, `constrained`, `ordinal(of:year:)`) are the proposal's; resolving fields is the JavaScript side's.
- `PluralOperands(formatted:)` reads the digits of a number as FormatNumericToString writes it; `PluralRules.select(locale:type:operands:)` is PluralRuleSelect, `categories(locale:type:)` lists a locale's categories in ECMA-402's order, and `locales` is Intl.PluralRules's available locales.
  A locale without rules of its own takes its longest prefix's, and with none has only `other`.
- `DecimalValue(parsing:)` reads a finite number as Number::toString writes it, sign and negative zero kept; `DecimalValue(exactly:)` is a finite Double's exact value, every digit of its binary fraction.
  `formatNumericToString(_:_:)` is FormatNumericToString under a `NumberDigitOptions` (the slots SetNumberFormatDigitOptions fills; the JavaScript side reads the options): its `formatted` digits have no sign, its `rounded` value keeps it.
- `partitionNumberPattern(_:_:)` is PartitionNumberPattern: an `IntlMathematicalValue` (a `DecimalValue`, an infinity, or not-a-number) under `NumberFormatOptions` (data locale without extensions, numbering system, `NumberStyle`, `NumberSignDisplay`, `NumberGrouping`, and digit options) gives `NumberFormatPart`s whose `type` raw values are `formatToParts`'s.
  `LocaleNumberFormat.of(locale:numberingSystem:)` gives a locale's data, falling back by truncation to `und` (through the locale with its likely script first, where that script is not its language's: `zh-TW` through `zh-Hant`), and to the locale's `latn` data for a numbering system it has none for.
- `NumberStyle.currency` carries `CurrencyFormatOptions`: the uppercase code, `CurrencyDisplay`, and `CurrencySign`, each enum's raw values the option's.
  The digit options are the caller's: `currencyDigits(_:)` gives the defaults SetNumberFormatDigitOptions takes.
  Its parts have the type `currency` for the code, symbol, or name.
  `LocaleCurrencyFormat.of(locale:numberingSystem:)` falls back as `LocaleNumberFormat.of` does; `CurrencyNames` takes an uppercase code and falls back to the code.
- `NumberStyle.unit` carries `UnitFormatOptions`: a sanctioned single unit or one per another, and `UnitDisplay`; its parts have the type `unit` for the unit's text and `literal` for the whitespace at its ends.
- `NumberFormatOptions.notation` is a `NumberNotation`, `.standard` by default; `.compact` carries `CompactDisplay`.
  The digit options are the caller's: SetNumberFormatDigitOptions' compact defaults are the JavaScript side's.
  Scientific and engineering parts end in `exponentSeparator`, `exponentMinusSign`, and `exponentInteger`; compact parts have the type `compact` for the abbreviation.
- `partitionNumberRangePattern(_:_:_:)` is PartitionNumberRangePattern: nil where either value is not a number (ECMA-402's RangeError), else `NumberRangePart`s with a `RangeSource`, an approximately sign (type `approximatelySign`) where both ends write the same.
- `DurationFormat(_:)` takes `DurationFormatOptions` (data locale without extensions, numbering system, `DurationFormatStyle`, each `DurationUnit`'s `DurationUnitOptions`, and `fractionalDigits`); `parts(of:)` takes `DurationFields` (ECMA-402's Duration Record) of integers as `DecimalValue`s and gives `DurationFormatPart`s, each with its singular unit, nil for a separator.
  The JavaScript side reads the options; `DurationUnit.style(given:baseStyle:previous:)` and `options(style:display:previous:twoDigitHours:)` are GetDurationUnitOptions around the reading of the display option, the second nil where ECMA-402 throws a RangeError, and `ClockPattern.of(locale:)` gives `twoDigitHours`.
- `Collator(_:)` takes `CollatorOptions` (data locale without extensions, `CollatorUsage`, `CollatorSensitivity`, `ignorePunctuation`, `numeric`, `CollatorCaseFirst`, and a collation type or `default`), each enum's raw values the option's; `compare(_:_:)` is CompareStrings, returning -1, 0, or 1.
  `Collator.availableLocales` is the system's; `Collator.localeData(locale:key:)` is [[SortLocaleData]] and [[SearchLocaleData]] for `co`, `kf`, and `kn`, and `ignoresPunctuationByDefault(locale:)` the locale's `ignorePunctuation` default.
- `ListFormat(locale:type:style:)` takes a data locale without extensions, a `ListFormatType`, and a `ListFormatStyle`, each enum's raw values the option's; `parts(of:)` is CreatePartsFromList, giving `ListFormatPart`s whose `type` raw values are `formatToParts`'s.
  Its patterns fall back as `LocaleFallback` does, to CLDR root's.
- `Segmenter(locale:granularity:)` takes a data locale without extensions and a `SegmenterGranularity`; `segments(of:)` takes a string's UTF-16 code units and gives every `Segment` in order, by UTF-16 offsets, with `isWordLike` for words.
- `DisplayNames(locale:style:type:languageDisplay:)` takes a data locale without extensions and the options' enums; `name(of:)` takes a code `DisplayNames.canonicalCode(_:type:)` gave (nil where ECMA-402 throws a RangeError) and gives its name, or nil where there is none, for the JavaScript side's `fallback`.
- `RelativeTimeFormat(locale:numberingSystem:style:numeric:)` takes a data locale without extensions, a numbering system, a `RelativeTimeFormatStyle`, and a `RelativeTimeFormatNumeric`; `parts(of:written:unit:)` is PartitionRelativeTimePattern for a finite value, given as a `DecimalValue` (negative zero for the past) and as Number::toString writes it, with a `RelativeTimeUnit` (`RelativeTimeUnit(singularOrPlural:)` is SingularRelativeTimeUnit).
  Its `RelativeTimeFormatPart`s have `NumberFormatPartType`s, and the unit on each piece of the number.
- `DateTimeFormat(_:)` takes `DateTimeFormatOptions` (data locale without extensions, calendar and numbering system by BCP 47 name, an IANA time zone or an offset such as `+05:30`, an hour cycle or nil for the locale's, the `DateTimeComponents` asked for, and the `DateTimeStyle`s).
  `pattern` is the UTS 35 pattern chosen, `resolvedComponents` and `resolvedHourCycle` what it shows, and `parts(ofEpochMilliseconds:)` is FormatDateTimePattern for a time value already clipped, giving `DateTimeFormatPart`s whose `type` raw values are `formatToParts`'s.
  `rangeParts(fromEpochMilliseconds:to:)` is PartitionDateTimeRangePattern for two time values already clipped, giving `DateTimeRangePart`s with a `RangeSource`.
  `DateTimeFormat.localeData(locale:key:)` is [[LocaleData]] for `ca` and `hc`, `defaultHourCycle(locale:)` the locale's own, and `hourCycle12(locale:)` and `hourCycle24(locale:)` its [[HourCycle12]] and [[HourCycle24]].

## Conformance

test262's `intl402` defines done.
It needs a JavaScript engine, so it runs in JSInterpreter, under that package's ratchet; this package has unit tests only.
How many pass is on [the conformance site](https://oncemoreintotheabyss.github.io/spec/).

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
