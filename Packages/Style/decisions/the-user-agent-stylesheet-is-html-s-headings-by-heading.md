# The user-agent stylesheet is HTML's, headings by `:heading(n)`

Written from section 15 of the HTML Standard, only with properties Style parses.
The heading rules use `:heading(n)` as the standard does, so a heading's size follows its level.
A selector whose subject needs `:heading` and has no ID, class, or type is filed under each of `h1` to `h6` (`HeadingBuckets`) instead of the universal bucket, so the user-agent rules are not tried against every element; `RuleSet.selectorCount` still counts it once.
`:heading` is a pseudo-class, so these rules have a class's specificity where `h1` had a type's; no other user-agent rule competes with them.
`DOMSelectorTree.headingLevel(of:)` applies `headingoffset` and `headingreset` (HTML, section 4.3.11.1), so author `:heading()` rules see the offsets; each offset is held at 9, the highest level, so a chain of large values cannot overflow.
