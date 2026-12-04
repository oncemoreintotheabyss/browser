/// Where the browser's settings are kept.
public protocol SettingsStore: Sendable {
  /// Replaces the saved settings with `settings`.
  func saveSettings(_ settings: BrowserSettings) async throws

  /// The saved settings, or the defaults when none have been saved.
  func loadSettings() async throws -> BrowserSettings
}
