# Find in page (issue 508) is one command, `find(_:direction:) async -> FindResult`, plus `endFind()`: the page keeps the text and the current match, so the same text again steps to the next or previous match, and new text starts over

Matching ignores case; every match is highlighted and the current one scrolled into view.
`async` because WebKit answers asynchronously; the result is returned rather than kept as observable state, since only the find bar that asked needs it.
The stepping rule (`FindResult.moving`) is here so both engines wrap alike.
Rejected: separate `findNext()` and `findPrevious()` commands (the page would need the text anyway, and a find bar sends the text every time), and options such as whole words or case-sensitive (not asked for; add a parameter when they are).
