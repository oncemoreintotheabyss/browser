# Font matching is implemented here; CoreText lists the faces

The CSS algorithm's style matching (stretch, then style, then weight, with its direction rules) is `FontFaceMatcher`, written out and tested with exact numbers.
CoreText supplies only the list of a family's faces and their traits.
Rejected: asking `CTFontDescriptorCreateMatchingFontDescriptor` for a family plus weight and slant traits.
Its tie-breaking is not CSS's (a request for 500 with only 400 and 700 installed must pick 400; CoreText's nearest-trait match is not documented to) and it cannot be tested without knowing a machine's fonts.

Where CoreText is relied on instead of the algorithm:

- Family lookup.
  A family name is matched by CoreText, without regard to case.
  CSS's rule that localized family names also match is whatever CoreText does.
- Traits.
  A face's weight is CoreText's normalized weight trait mapped to the CSS scale (`CoreTextTraitScale`), not the font's `OS/2` weight class: some system fonts have no `OS/2` table (Courier) or report 400 for every named instance (San Francisco, New York).
- Italic and oblique are one thing.
  CoreText has a single italic trait, so `italic` and `oblique` both prefer any slanted face.
- Per-character fallback (steps 5 to 7 of the algorithm: the next family that has the character, then system fallback) happens while shaping, by CoreText's cascade, with the request's later families at the front of the cascade list.
- Not implemented: `font-variation-settings` and matching against a variable font's axis ranges (a variable face is matched through its named instances), `font-synthesis`, `unicode-range`, `font-size-adjust`, and `font-language-override`.
