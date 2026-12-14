# Words for selection come from CoreFoundation's tokenizer

`WordBoundaries.word(at:in:)` asks `CFStringTokenizer` (`kCFStringTokenizerUnitWord`) for the token at the offset, or at the one before it so that a point at a word's end still finds the word; it follows UAX #29 and uses the system's dictionaries for scripts without spaces, the same tokenizer `DictionaryWordBreaks` uses.
Outside words it gives the run of white space, or one grapheme cluster (punctuation), which is what double-clicking does in browsers.
Rejected: a UAX #29 implementation of our own (Unicode's `WordBreakTest.txt` would be its suite, but dictionary scripts would still need the system) and Foundation's `enumerateSubstrings(options: .byWords)` (the same tokenizer behind an `NSString` API, without a way to ask for one offset).
Selection itself is not here: the caller maps the range back to the DOM.
