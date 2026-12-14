# The package is named `DocumentLoader`

It collides with nothing in Foundation, SwiftUI, WebKit, or UniformTypeIdentifiers (checked against the SDK's headers and Swift interfaces), and neither do its public types.
WebCore has a `DocumentLoader`, but it is not public API.
Rejected: `Loader` (too vague next to `Fetch`), `Navigation` (a larger job that will use this), and `HTMLLoader`.
