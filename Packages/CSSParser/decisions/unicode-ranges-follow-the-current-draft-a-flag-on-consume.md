# Unicode ranges follow the current draft: a flag on "consume a token", off by default

`nextToken(unicodeRangesAllowed: true)` produces a unicode-range token where the text allows one; otherwise `U+26` is an identifier and a number.
The parser will set the flag only while consuming the value of a `unicode-range` descriptor.
Rejected: always producing the token as older drafts did (it breaks selectors such as `u+a`), and re-parsing the range out of ordinary tokens as the 2019 draft did (the current draft dropped it).
The corpus has no unicode-range cases, so hand-written fixtures cover it.
