# Regular expressions run in JSRegExp

(issue 1276), the repo's ECMAScript engine, with the `v` flag (and `i` for `ignoreCase`), as the standard compiles them.
It replaced the system ICU (`uregex`) and `ECMAScriptRegexpTranslator`, which rewrote `[^]` and `[]` for ICU and still differed where the data reached: an optional group whose iteration matched the empty string captured `""` instead of staying undefined (`*{}**?`), and ICU accepted syntax the `v` flag rejects (possessive quantifiers, atomic groups, `[(]`).
A component keeps the compiled `JSRegExpMatcher`; equality and hashing use the source and case flag.
There is no step limit, as there was none with ICU.
Rejected: Swift's `Regex` and `NSRegularExpression`, other dialects.
