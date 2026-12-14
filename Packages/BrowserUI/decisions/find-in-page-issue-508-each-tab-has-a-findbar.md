# Find in page (issue 508): each tab has a `FindBar` (shown, text, last result) under the navigation bar, opened by Edit > Find… (Command-F), as in Safari

Each change of the text searches from the start; Return and Find Next (Command-G) go forward, Find Previous (Shift-Command-G) back; both open the bar again with the last text when it is hidden.
Done or Escape hides it and ends find on the page, keeping the text.
The count reads "2 of 5" or "Not found".
A result that arrives after the text changed again is dropped.
Switching engines hides the bar.
Rejected: SwiftUI's `findNavigator` (it works only with text views, not an engine's content), and one bar per window (the text and result belong to the page in the tab).
