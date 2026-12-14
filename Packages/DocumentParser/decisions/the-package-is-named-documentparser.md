# The package is named `DocumentParser`

It collides with nothing in Foundation, SwiftUI, or WebKit (checked against the SDK's headers and Swift interfaces).
Rejected: `HTMLDocument` (the DOM interface of that name will want it in the Bindings or Document package), `DOMParser` (a web API a binding will expose), and `HTMLTreeBuilder` (taken by `HTMLParser`).
