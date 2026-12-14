# Selectors did not need the parser to take component values, so it still takes text only

The Selectors package was the first caller that starts from component values (a qualified rule's prelude, the arguments of `:is()`).
It matches its grammar against them directly, as `CSSAnPlusB(_:)` does, and wanted two things: `CSSComponentValue.tokenKind` and `isWhitespace` made public, and identifier and string serialization.
None of the parser's entry points is useful to it on component values: "parse a comma-separated list of component values" drops the empty group after a trailing comma, which a selector list must reject, so Selectors splits at commas itself.
Add component value input when a caller needs rules or declarations out of component values, which CSS Nesting and Style may.
