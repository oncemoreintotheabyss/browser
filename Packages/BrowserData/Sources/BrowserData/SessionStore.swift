/// Where the browser's open windows and tabs are saved between launches.
public protocol SessionStore: Sendable {
  /// Replaces the saved session with `session`.
  func saveSession(_ session: SavedSession) async throws

  /// The session saved last, or `nil` when none has been.
  func loadSession() async throws -> SavedSession?
}
