# An atomic inline is a span that stands as U+FFFC

`TextSpan(atomicInline:font:)` makes a span whose text is one U+FFFC OBJECT REPLACEMENT CHARACTER, whatever `text` is later set to.
Everything that works on text then works on it unchanged: offsets, the lines' tiling, itemization (it is its own span, so its own item), and the bidirectional algorithm, where U+FFFC is a neutral (Bidi_Class ON), which is what CSS Writing Modes 3 §2.4.3 asks of atomic inlines.
Rejected: a separate list of objects at text positions (two kinds of position to keep in step), and a new case of a content enum on `TextSpan` (not additive: Layout is written against `TextSpan(text:font:)` now).

Breaking around it is CSS Text 3 §5.5's rule, not Unicode's: a break is allowed before and after every atomic inline, even next to U+00A0 or punctuation that UAX #14 would keep (rules LB13 to LB19), but never next to other glue (GL), a word joiner (WJ), a zero width joiner, or a combining mark.
It is `LineBreakRules.atomicInlineRule`, after rules LB4 to LB8a (CSS keeps "no break before a space"), and fires only for units marked atomic, so the conformance file is untouched.
Combining marks do not attach to an atomic inline (rule LB9 would make them part of it): a mark after one is its own unit, and the rule keeps the break away from it, as web-platform-tests `line-breaking-atomic-017.html` expects (no break between the object and U+034F, nor between U+034F and the next letter).
Rejected: breaking it as an ideograph (ID), as the earlier plan said: then `img:` and `(img` could not break, and web-platform-tests `line-breaking-atomic-009.html` says `img:` does.

Its width is charged to its character in `AdvanceTable`, so fitting needs nothing new; it is never shaped.
A line's `ascent` and `descent` stay the fonts' only, and a line holding nothing but atomic inlines reports zero for both: aligning the object (`vertical-align`) and the strut are Layout's, and an object's own ascent would be wrong for every value but `baseline`.
