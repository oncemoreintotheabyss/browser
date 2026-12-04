# Changelog

## Unreleased

- `Engine.identifier`: a stable, reverse-DNS-style string that tells engines apart and can be stored, separate from the display `name`.
- `Page.lastNavigationFailure` and `NavigationFailure`: a failed navigation is observable state, with an engine-neutral reason (cancelled, cannot connect to host, cannot find host, no network, timed out, TLS failure, other), the URL that failed, and the engine's description.
- `Engine` and `Page`: the protocols an engine conforms to. An engine has a name and makes pages; a page has observable navigation state, navigation commands, and a content view.
- Generated the EngineInterface package.
