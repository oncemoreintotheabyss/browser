# Exit tests are not used

A test that expects a process to crash (Swift Testing's `#expect(processExitsWith:)`) hung `swift test` on this machine instead of finishing, so the stress mode's trap is not tested by crashing; the tests check instead that a value without a root names a dead row that stays dead.
