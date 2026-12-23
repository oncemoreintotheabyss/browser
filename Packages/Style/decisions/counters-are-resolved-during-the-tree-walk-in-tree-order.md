# Counters are resolved during the tree walk, in tree order

`counter-reset`, `counter-increment`, and `counter-set` are `StyleOutput` properties (lists of `CounterChange`, a value left out filled in when computed), so `getComputedStyle()` reads them; the tree walk reads them from the computed style.
They began as Style's own properties, like `content`, and moved when a page needed their computed values (#2391).
The tree walk keeps CSS Lists 3, section 4.4's CSS counters sets (`CounterScopes`): each element and generated pseudo-element inherits counters from its preceding sibling or parent and their values from the element before it in tree order, then applies reset, increment (with the implicit `list-item` increment of section 4.6), and set, unless it is `display: none` (section 4.5); `counter()` and `counters()` read the result, and instantiate a counter at 0 when there is none.
Only the sets an unfinished parent or the next sibling still needs are kept.
HTML's list attributes are presentational hints (`PresentationalHints`): `li value` as `counter-set: list-item value`, `ol start` and `reversed` as `counter-reset`, as section 15.3.7 of the HTML Standard says, in the user-agent origin after every user-agent rule; an element with one is not shared through the style cache.
A reversed counter given no starting value gets section 4.4.2's value only for `list-item`, from the list's own `li` elements in the DOM (their `value` attributes included); computing it in general needs the styles of elements not yet styled, so other reversed counters start at 0.
`::marker` rules are filed in the rule set now, and the user-agent stylesheet gives markers `white-space: pre`; other `::marker` property restrictions (section 3.1.1) are not applied.

Counter styles: `decimal`, `decimal-leading-zero`, the numeric scripts of CSS Counter Styles 3, section 6.1, `lower-roman` and `upper-roman` (1 to 3999), `lower-alpha`, `upper-alpha`, `lower-latin`, `upper-latin`, `lower-greek`, and the bullets `disc`, `circle`, `square`, `disclosure-open`, and `disclosure-closed`.
The other predefined styles (CJK, Hebrew, Armenian, Georgian, kana, Ethiopic) and `@counter-style` rules, which are dropped, fall back to `decimal`, which is what a style that does not exist does.
Rejected: a counters pass over the finished styled tree, which would have to write text into the tree after the fact.
