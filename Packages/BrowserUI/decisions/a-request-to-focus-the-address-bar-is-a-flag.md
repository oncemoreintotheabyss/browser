# A request to focus the address bar is a flag the address bar clears once it has taken the focus (`isAddressBarFocusRequested`, `addressBarTookFocus()`), replacing the request counter

A tab opened by Command-T asks for the focus before its address bar exists; the address bar reads the flag when it appears.
A counter could not tell a new request from one already honored when a tab is shown again.
