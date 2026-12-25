# A request to focus the address bar is a flag the address bar clears once it has taken the focus (`isAddressBarFocusRequested`, `addressBarTookFocus()`)

Open Location and a new tab ask through the view model (`focusAddressBar()`); `AddressBar` then focuses itself and selects all its text (`TextField(text:selection:)`).
A tab opened by Command-T asks for the focus before its address bar exists; the address bar reads the flag when it appears.
Rejected: a counter of requests, which could not tell a new request from one already honored when a tab is shown again.
Rejected: a `FocusState` binding passed down from the commands, which a `Commands` value cannot own.
