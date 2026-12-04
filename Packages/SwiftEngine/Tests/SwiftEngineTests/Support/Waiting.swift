import Testing

/// Suspends until `condition` is true, checking every few milliseconds.
/// Records an issue and returns if it is still false after `timeout`.
@MainActor
func wait(
  upTo timeout: Duration = .seconds(20),
  until condition: @MainActor () -> Bool,
  sourceLocation: SourceLocation = #_sourceLocation
) async throws {
  let clock = ContinuousClock()
  let deadline = clock.now + timeout

  while !condition() {
    guard clock.now < deadline else {
      Issue.record("Timed out waiting for the condition", sourceLocation: sourceLocation)
      return
    }

    try await Task.sleep(for: .milliseconds(10))
  }
}
