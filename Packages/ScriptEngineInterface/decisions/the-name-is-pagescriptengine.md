# The name is `PageScriptEngine`

`EventLoop` already has a `ScriptEngine` protocol (its callbacks, jobs, and exceptions), which an engine also implements.
A second `ScriptEngine` would make every file that imports both ambiguous.
