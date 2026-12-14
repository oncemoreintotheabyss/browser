# Proxy sign-in (issue 712): `SignInPrompts` queues the sign-ins proxies ask for and shows one at a time; `ask(_:)` waits until the user answers

The browser window in front (the first when none has come to front yet) shows it as `SignInSheet`: user name (filled in again when the proxy refused it), password, and Save in Keychain, off by default; Cancel answers nothing and the proxy's 407 is the page.
The sheet cannot be swiped away, so every sign-in is answered.
The types are BrowserUI's own (host, port, realm, user name), so this package does not depend on Fetch; the app converts.
Rejected: a window of its own on macOS (a sign-in belongs to the window whose page asked), and an alert (no room for the save choice).
