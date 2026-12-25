# Segmentation is Swift's grapheme breaking and Core Foundation's tokenizer

Grapheme clusters are Swift's `Character`s, which follow UAX 29's extended grapheme clusters; decoding replaces a lone surrogate with U+FFFD, one code unit for one, so the offsets stay the string's.
Words and sentences come from `CFStringTokenizer` with `kCFStringTokenizerUnitWordBoundary` and `kCFStringTokenizerUnitSentence` for the locale, which runs ICU's break iterators underneath; any text the tokenizer leaves between or after its tokens becomes a segment of its own, so the segments always cover the string.
Rejected: our own UAX 29 rules with the Unicode property data, a second implementation of what the system already ships, and Foundation's `enumerateSubstrings(options: .byWords)`, which skips the spaces and punctuation between words that Intl.Segmenter must give.
A word segment is word-like when it holds a letter or a number, standing in for ICU's rule status, which the tokenizer does not expose.
