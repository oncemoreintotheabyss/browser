# JSONBenchmark

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

Timing Infra's JSON parser and serializer against parsers tuned for years: Foundation's `JSONSerialization` and `JSONDecoder`/`JSONEncoder`, JavaScriptCore's `JSON.parse` and `JSON.stringify` through the framework, and JSInterpreter's, which parse with Infra's JSON text grammar.
It reports numbers to read, not a pass or a fail; nothing depends on it.

Not here: the parsers themselves (Infra, JSInterpreter), and their conformance (Infra's and JSInterpreter's ratchets).

## Contract

- `JSONCandidate`: one parser and serializer, given a document's text with `prepare(_:)` outside the timed work, then timed in `parse()` and `serialize()`.
  `InfraCandidate`, `JSONSerializationCandidate`, `CodableCandidate` (through `AnyJSON`, since the documents have no schema), `JavaScriptCoreCandidate`, and `JSInterpreterCandidate`.
- `Timing`: the durations of a job's runs, their median, fastest, and slowest, measured on `ContinuousClock` after warm-up runs.
- `Benchmark(warmUps:rounds:)`: `rows(documents:candidates:)` times each document with each candidate, and `report(_:)` writes them as a Markdown table.

Consumed: Infra, JSInterpreter and JSHeap (a realm, and a string in it), JSNumerics (Number::toString for Infra's serializer), Foundation, and JavaScriptCore.

## Running it

`script/benchmark` builds the `json-benchmark` executable in release mode and runs it on nativejson-benchmark's `canada.json` (numbers), `citm_catalog.json` (objects), and `twitter.json` (strings and Unicode), which `script/bootstrap` fetches from the project's fork.
It is heavy, and not part of `script/test`: run it while nobody is at the keyboard.
The tests check that each candidate's output means what it read, on a small fixture, so that what is timed is work done right.

Each parser reads its natural input: Infra, JavaScriptCore, and JSInterpreter a string (already in the engine for the two engines), Foundation's bytes.
Each candidate's serializer writes what its own parse made.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
