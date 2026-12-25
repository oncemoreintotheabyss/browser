# Collation is Foundation's string comparison

`Collator.compare` is `String.compare(_:options:locale:)`, which is the system's ICU collation: the locale carries the collation type and the case order as `co` and `kf` keywords, and the sensitivity and `numeric` become `CompareOptions`.
Rejected: our own Unicode Collation Algorithm with CLDR's root table and tailorings, a large table and a second implementation of what the system already ships.
Foundation ignores `kn` and `ka` in the locale, so `numeric` is the `.numeric` option, and `ignorePunctuation` removes spaces and punctuation before comparing, which is what `alternate=shifted` does at the default tertiary strength.
Known limit: Foundation's comparison without `.literal` folds width and kana differences (`Ａ` equals `A`), where ICU's tertiary strength does not; `.literal` would also drop canonical equivalence, which ECMA-402 requires.
The collation types are the root's, `emoji` and `eor`, as `LocaleInfo.collations(of:)` gives, so `de-u-co-phonebk` resolves to the default collation.
