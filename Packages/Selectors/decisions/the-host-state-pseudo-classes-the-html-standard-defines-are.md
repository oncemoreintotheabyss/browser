# The host-state pseudo-classes the HTML Standard defines are supported, except `:-webkit-autofill`

HTML, section 4.16.3, defines `:autofill`, `:modal`, `:open`, `:popover-open`, `:user-valid`, `:user-invalid`, `:in-range`, `:out-of-range`, the media element states, and `:state()`; they are host state like the rest, so each is an `ElementState` case, and `:state()` is `PseudoClass.customState` with its own protocol method because its argument is open-ended.
Not done: `:-webkit-autofill`, a legacy alias whose serialization nothing here can check yet.
`:heading` / `:heading()` (issue 1102) ask the tree for a level with `headingLevel(of:)`, not an `ElementState`, because the level is a number; the protocol extension's default reads `h1` to `h6` so that no conformer has to change, and a tree that applies `headingoffset` overrides it.
The argument is integers only, clamped to 32 bits, as wpt's `parse-heading.html` wants (no An+B, no `calc()`).
A custom state is allowed after `::part()` only.
