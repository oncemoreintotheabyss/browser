# Fixtures are ported by a Ruby script that reads test262 as text

Rejected: running the test262 files in Node with the functions under test instrumented, which would port more cases with less code, because it executes downloaded files and makes the fixtures depend on V8's behavior rather than on what the tests assert.
Rejected: a JavaScript parser dependency for the port script; the patterns ported are single-line assertions and a string scan is enough.
