# Justification widens text without spaces in two steps

Word separators and the sides of Chinese, Japanese, and other wide characters share a line's free room equally.
The sides of Thai, Khmer, Lao, and Myanmar characters take room only on a line that has none of those, because CSS Text 3 says such scripts "prioritize stretching spaces".

Hangul is with the second group, though the spec lists it with Chinese and Japanese.
Korean puts spaces between its words, and the spec lets a language's tradition rule an opportunity out.
Widening every syllable of a line that has spaces was rejected for that reason.

The added room belongs to the character on its left, as a widened space's does, so an inline box that ends there grows by it.
Putting it outside the box, as the rules for `letter-spacing` say, was rejected: the underline of a phrase would break wherever an element inside it ended.
