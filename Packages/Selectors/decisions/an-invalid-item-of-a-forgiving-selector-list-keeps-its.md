# An invalid item of a forgiving selector list keeps its source text, and matches nothing

(issue 1101).
Selectors Level 4, section 16.1, says to remove it; wpt and browsers serialize it as written (`:is(a, :unknown)`, `:is(,,,)` as `:is(, , , )`), which needs the text, not a reserialization of its tokens (`[attr='value']` keeps its quotes).
Component values carry only source ranges, so the parser takes the stylesheet's text as `source`; without it the item is dropped.
A list whose argument is only whitespace has no items, so `:is( )` is `:is()`.
A bad token anywhere in the argument (an unmatched `)`, `]`, or `}`, a bad string or URL) makes the selector invalid, since the argument is still an `<any-value>` (issue 1104).
Rejected: a third case in each list item (valid, forgiven) through `SelectorList.selectors`, which every matcher and Style's walkers would have to step around; an `&` in a forgiven item still does not count for `containsNestingSelector`.
