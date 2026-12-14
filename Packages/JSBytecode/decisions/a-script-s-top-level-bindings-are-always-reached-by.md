# A Script's top-level bindings are always reached by name

`var` and functions are properties of the global object and `let`, `const`, and `class` are in the realm's global declarative record, so later scripts (a REPL's next line, the next `<script>`) see them.
Rejected: registers or slots for a Script's own uses of its top-level `let`, which would be faster but would need the global record to share storage with the frame.
