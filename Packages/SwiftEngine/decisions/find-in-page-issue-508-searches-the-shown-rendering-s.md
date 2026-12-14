# Find in page (issue 508) searches the shown rendering's text (`PageText.matches(of:)`): each laid-out text node's DOM data, in tree order, ignoring case (Foundation's case-insensitive compare), with offsets in UTF-16 code units as the DOM counts them

The current match becomes the DOM selection, so Paint highlights it the way it highlights a selection, and is scrolled to a third of the way down the viewport.
`endFind()` drops the selection only while it is still find's.
Only the current match is highlighted: painting every match needs a second highlight color in Paint.
A match does not span two text nodes, and text that is not laid out (hidden, or below the rendered part) is not found.
