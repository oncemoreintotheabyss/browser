import Foundation

/// Waits until `condition` holds, checking every few milliseconds, for work
/// that finishes on another task. Gives up after `timeout`. A condition that
/// throws counts as not holding yet.
///
/// - Returns: Whether the condition held before the timeout.
@MainActor
func eventually(
  timeout: Duration = .seconds(2),
  _ condition: @MainActor () async throws -> Bool
) async -> Bool {
  let deadline = ContinuousClock.now + timeout
  while ContinuousClock.now < deadline {
    if (try? await condition()) == true { return true }
    try? await Task.sleep(for: .milliseconds(5))
  }
  return (try? await condition()) == true
}
