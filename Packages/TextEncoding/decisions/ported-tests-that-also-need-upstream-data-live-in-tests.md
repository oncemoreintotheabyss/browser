# Ported tests that also need upstream data live in `Tests/Fixtures/WPTData/`

, not `Tests/Fixtures/WPT/`.
Every JSON file under `WPT/` is run as-is by `WPTPortedTests`; a file under `WPTData/` is read by the one Swift test that combines it with data from `Suites/wpt`, so each upstream file still has exactly one ratchet check.
