# test262's generated tests are read in place; the rest is ported to fixtures

The generated files are machine-written in three shapes and 2.9 MB, so reading them from `Suites/` at test time (as JSParser does) keeps the repo small and follows upstream exactly.
The hand-written tests come in many shapes, so a Ruby script extracts the ones it understands into reviewed fixtures (as JSNumerics does).
Rejected: fixtures for the generated tests (megabytes of copies); running the hand-written tests in place (it means guessing their shape on every run).
