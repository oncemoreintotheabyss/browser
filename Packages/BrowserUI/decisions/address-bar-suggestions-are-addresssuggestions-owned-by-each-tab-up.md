# Address bar suggestions are `AddressSuggestions`, owned by each tab: up to three bookmarks whose title or URL contains the text, then history pages as ranked by the store, eight at most, each URL once

They update on every change of the typed text, a newer lookup replacing an older one.
They show in an overlay at the top of the tab's content, under the address bar, only while there is typed text.
Down and Up move a highlight (`onKeyPress` on the text field, checked to reach it in the running app); Return opens the highlighted one, or what was typed when none is; Escape hides them and keeps the text; clicking one opens it.
The arrow keys are left to the text field when there are no suggestions.
Rejected: a popover (on macOS it takes the key focus from the text field).
