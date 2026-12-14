# The package is named `Fetch`

after the standard.
Its top-level types `Request`, `Response`, `Method`, and `Header` collide with nothing top-level in Foundation, SwiftUI, Network, or UniformTypeIdentifiers (SwiftUI's `FetchRequest` is why the names are not prefixed).
No type is named `Fetch`; the entry point is `Fetcher`.
