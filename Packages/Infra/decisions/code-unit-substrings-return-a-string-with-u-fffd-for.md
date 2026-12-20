# Code unit substrings return a String with U+FFFD for a split surrogate pair

Chosen: `codeUnitSubstring` returns a `String`, and a position between the two halves of a surrogate pair leaves U+FFFD where the half would be.
The standard gives the lone surrogate, which a `String` cannot hold.
This matches DOM's character data offsets (`Packages/DOM/decisions/character-data-offsets-count-utf-16-code-units.md`), which take substrings the same way.
Rejected: returning UTF-16 code units (`[UInt16]`), which keeps the surrogate but makes every caller convert back to a `String`, and no caller in the repo stores strings as UTF-16.
Rejected: returning nil for a split pair, which turns a lossy edge case into an optional every caller must unwrap.
