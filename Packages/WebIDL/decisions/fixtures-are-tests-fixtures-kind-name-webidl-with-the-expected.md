# Fixtures are `Tests/Fixtures/<Kind>/name.webidl` with the expected listing next to them (`.tokens` for the lexer, `.parsed` for the parser: the definitions written back with locations, then the diagnostics; `.merged` and `.diagnostics` for the model)

`WEBIDL_RECORD_FIXTURES=1` writes a missing listing; `CONFORMANCE_RATCHET=record` writes the expected-failure lists.
