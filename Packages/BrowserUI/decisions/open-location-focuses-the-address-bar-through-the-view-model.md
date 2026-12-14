# Open Location focuses the address bar through the view model: `focusAddressBar()` bumps `addressBarFocusRequestCount`, and `AddressBar` focuses itself and selects all its text (`TextField(text:selection:)`) when the count changes

(The counter was later replaced by a flag, see above.)
A count rather than a Boolean so two requests in a row are two changes.
Rejected: a `FocusState` binding passed down from the commands, which a `Commands` value cannot own.
