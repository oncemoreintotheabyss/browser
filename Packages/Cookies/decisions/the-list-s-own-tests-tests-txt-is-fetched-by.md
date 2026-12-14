# The list's own `tests/tests.txt` is fetched by `script/bootstrap` at the same commit and run under the ratchet

Its inputs are domain names as typed, so the test turns each into a URL's host first; `null` and a leading dot, which no host has, count as having no registrable domain.
