# Requiring the test server is its own switch, not `CI`

Issue 1367 asked for the same switch as reasonless skips, but CI runs no server yet, so tying it to `CI` would turn every needs-server case red in CI the day its package is ported.
CI sets `CONFORMANCE_REQUIRE_TEST_SERVER=1` in the same change that starts the server (issue 1003).
