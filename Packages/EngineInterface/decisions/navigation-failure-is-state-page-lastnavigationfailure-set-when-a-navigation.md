# Navigation failure is state, `Page.lastNavigationFailure`, set when a navigation fails and reset to `nil` when the next one starts

Rejected: `async throws` navigation commands (would miss failures of navigations the page starts itself, such as a followed link, and the commands are synchronous by an earlier decision) and an event stream (see the decision on `Page` state below).
