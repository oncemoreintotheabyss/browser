# JSShell

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

JSShell is the engine's command-line tool: a REPL that keeps one realm across lines and prints each line's completion value, and a script runner. It is a thin layer over `Packages/JSInterpreter/`; everything it shows comes from `JSRuntime`.

```sh
Packages/JSShell/script/run            # a REPL
Packages/JSShell/script/run file.js    # run a file; exit 1 if it throws
```

## Contract

An executable, not a library: nothing depends on it. `Shell` (in `Sources/JSShell/Shell.swift`) is the part the tests drive: `evaluate(_:)` returns a value as a console shows it, an error (`Uncaught ...` or `SyntaxError: ...`), or `incomplete` when the input stopped in the middle of something and the REPL should read another line.

Consumed: `Packages/JSHeap/` and `Packages/JSInterpreter/`, by relative path.

## Conformance

None of its own: test262 runs in JSInterpreter. The tests check the REPL's behavior on a few sessions.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The tool is named JSShell**, after the shells other engines ship for the same purpose (SpiderMonkey's `js` shell, V8's `d8`, JavaScriptCore's `jsc`), and in this repo's naming (`HeadlessShell`). Its product is `JSShell`, as `HeadlessShell`'s is.
- **A line that ends in the middle of a construct continues on the next.** The parser's "Unexpected end of input" (and an unterminated template or comment) means read more; any other syntax error is shown. Rejected: counting brackets, which strings, templates, comments, and regular expressions make wrong.
- **Results are shown without running user code.** `JSRuntime.display` reads data properties only; a getter shows as `[Getter/Setter]`. A REPL that calls `toString` to show a value can loop or throw while showing it.
- **Uncaught exceptions go to standard error when running a file, and the exit status is 1.** `print` goes to standard output.
