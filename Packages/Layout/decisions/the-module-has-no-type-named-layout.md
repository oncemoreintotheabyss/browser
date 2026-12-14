# The module has no type named `Layout`

`DisplayList` has a type with the module's name and pays for it (see its `AGENT.md`).
Here the entry point is `DocumentLayout`, so `Layout.Fragment` always means the module's.
In a file that also imports SwiftUI, which has a `Layout` protocol, write `Layout::Fragment`.
