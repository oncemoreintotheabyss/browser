# JSShell

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

JSShell is the engine's command-line tool: a REPL that keeps one realm across lines and prints each line's completion value, and a script runner.
It is a thin layer over `Packages/JSInterpreter/`; everything it shows comes from `JSRuntime`.

```sh
Packages/JSShell/script/run            # a REPL
Packages/JSShell/script/run file.js    # run a file; exit 1 if it throws
```

## Contract

An executable, not a library: nothing depends on it.
`Shell` (in `Sources/JSShell/Shell.swift`) is the part the tests drive: `evaluate(_:)` returns a value as a console shows it, an error (`Uncaught ...` or `SyntaxError: ...`), or `incomplete` when the input stopped in the middle of something and the REPL should read another line.
`runPendingJobs()` then runs the promise jobs the input queued, as a host does after each script, and returns what stopped them, if anything.

Consumed: `Packages/JSHeap/` and `Packages/JSInterpreter/`, by relative path.

## Conformance

None of its own: test262 runs in JSInterpreter.
The tests check the REPL's behavior on a few sessions.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
