# The suite's own JSON export is committed as a fixture, `Tests/Fixtures/cache-tests/tests.json`, with its license; the suite itself is not fetched at test time

The repo's rule is to fetch suites, never commit them, but this suite's tests are JavaScript modules (templates merged at import), and only a JavaScript engine can turn them into data; `test-engine/export.mjs` upstream exists to print exactly this JSON.
Committing the export keeps the `jsc` shell out of the tests and `script/bootstrap`, and the tests are the suite's data, unchanged.
`script/export-cache-tests` regenerates the folder from the pinned commit: it fetches the suite with `script/fetch-suite` and imports `tests/index.mjs` in a module run by the `jsc` shell that ships with macOS (`jsc -m`), whose output is byte-identical to upstream's Node export.
The module sits in a temporary folder and imports the suite by absolute path, so nothing is written into the shared suite cache.
Node was the tool until 2026-12-13, when JavaScript in tooling moved to JavaScriptCore (#1343).
The BSD-3-Clause license allows redistribution with its notice, which is `LICENSE.md` beside it.
Rejected: running the export in `script/bootstrap` (a JavaScript engine in every machine's and CI's setup for one package), and transcribing the tests into Swift by hand (480 tests, and the transcription would drift).
