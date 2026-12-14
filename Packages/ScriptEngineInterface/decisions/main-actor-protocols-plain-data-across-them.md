# Main actor protocols, plain data across them

Realms and engines are `@MainActor`: the DOM they will reach through bindings is the page's, and the page lives on the main actor in `SwiftEngine`.
JavaScriptCore's objects are not `Sendable`, and the project's own engine keeps a noncopyable heap; a main actor class wraps either.
What crosses the seam is plain `Sendable` data (`ScriptSource`, `ScriptError`, `ConsoleMessage`), never an engine's value type.
Rejected: an `evaluate` that returns a script value, which would need a value type of the seam's own and is only wanted by tests; tests observe scripts through the console instead.
