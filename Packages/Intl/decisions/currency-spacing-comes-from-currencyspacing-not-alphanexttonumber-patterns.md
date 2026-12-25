# Currency spacing comes from currencySpacing, not alphaNextToNumber patterns

A currency next to the digits is spaced from them by UTS 35's currency spacing: where the currency's character beside the digits is not a symbol or a separator, and the number's character beside it is a digit, the locale's `insertBetween` goes between them, so `USD` in `¤#,##0.00` writes `USD 1.00` with a no-break space.
Rejected: CLDR's `standard-alphaNextToNumber` and `accounting-alphaNextToNumber` patterns, a newer second set of patterns for the same case, which would double the data and give the same text for the locales checked.
Every locale in CLDR 49 has the same `currencyMatch` and `surroundingMatch` sets and the same text before and after the currency, so `currency-formats.txt` keeps only that text; `script/generate-locale-data` stops if a later CLDR has other sets.
A plus sign for a pattern whose negative subpattern has no minus sign, such as an accounting pattern's parentheses, goes before the positive affixes, as ICU does, rather than taking the parentheses.
For `currencyDisplay: "name"` the number is written by the decimal pattern and put beside the plural name by the locale's unit pattern, ignoring `currencySign`.
