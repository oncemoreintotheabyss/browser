# The transport is a protocol, `HTTPTransport`

, so tests use `FixtureTransport` (files in `Tests/Fixtures/Responses/` with WPT-style `.headers`, `Location` for a redirect) and never touch the network, and a Fetch package can replace it.
