# Thai, Lao, Khmer, and Myanmar break at words from CoreFoundation's tokenizer

Inside each run of line breaking class SA, `DictionaryWordBreaks` asks `CFStringTokenizer` (`kCFStringTokenizerUnitWord`, declared in the SDK's public `CFStringTokenizer.h`) for word boundaries, and `BreakOpportunityFinder` allows a break at each one that starts a character, before `white-space` and the rest are applied (so `nowrap` still holds).
The tokenizer uses the system's dictionaries; on macOS 27.2 it splits all four scripts into words.
The untailored algorithm still resolves SA to AL, so the conformance file is untouched.
Rejected: ICU's `ubrk` dictionary break iterator (no public header in the SDK, as for the rest of ICU's iterators); a break between every pair of letters, which CSS Text 3 §5.5 allows only when the UA cannot find words.
Because word lists are the system's, `DictionaryBreakTests` uses common words and the fake, not exact sentences in rare vocabulary.
