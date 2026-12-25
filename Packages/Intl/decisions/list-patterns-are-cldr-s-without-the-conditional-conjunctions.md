# List patterns are CLDR's, without the conditional conjunctions

`ListFormat` joins items by the patterns in each locale's `listPatterns.json`, generated into `list-patterns.txt`.
Rejected: Foundation's `ListFormatter`, which has no type or style, so it cannot give `or` lists, unit lists, or short and narrow patterns.
Known limit: CLDR's XML marks a few patterns as depending on the next item (Spanish `y` becoming `e` before an `i` sound, `o` becoming `u` before an `o` sound, Hebrew `ו` before a non-Hebrew word), which ICU applies in code; cldr-json keeps only the plain pattern, so `ListFormat` always writes `y`, `o`, and `ו`.
