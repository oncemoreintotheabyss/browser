# Address bar suggestions are `AddressSuggestions`, owned by each tab: up to three bookmarks whose title or URL contains the text, then history pages as ranked by the store, eight at most, each URL once

They update on every change of the typed text, a newer lookup replacing an older one.
They show only while there is typed text, the best next to the field (`AddressSuggestionPlacement`): on macOS above the address capsule, best at the bottom (issue 1509); on iOS and iPadOS in an overlay under the address bar, best at the top.
Down and Up move a highlight (`onKeyPress` on the text field, checked to reach it in the running app); Return opens the highlighted one, or what was typed when none is; Escape hides them and keeps the text; clicking one opens it.
Above the field, Up from the field starts at the best and Down from the field starts at the top; moving past the best returns to the field.
The arrow keys are left to the text field when there are no suggestions.
Rejected: a popover (on macOS it takes the key focus from the text field).
