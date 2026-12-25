# Currency digits come from ISO 4217, not CLDR

`currencyDigits(_:)` gives the minor units of ISO 4217's list one, as ECMA-402's CurrencyDigits says, and 2 for a code the list has no number for (such as `XAU`) or does not have.
Rejected: CLDR's `currencyData.json` fractions, which ICU and so V8 and SpiderMonkey use; they differ from ISO 4217 for a few currencies (CLDR gives 0 where ISO gives 2 or 3 for some whose minor units are not used in cash), and the spec names ISO 4217.
The list is not versioned, so `script/generate-locale-data` fetches the current one and writes its publication date into `currency-digits.txt`.
