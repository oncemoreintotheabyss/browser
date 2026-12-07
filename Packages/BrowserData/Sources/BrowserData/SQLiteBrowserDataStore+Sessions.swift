import Foundation

extension SQLiteBrowserDataStore: SessionStore, SettingsStore {
  private static let sessionDocument = "session"
  private static let settingsDocument = "settings"

  public func saveSession(_ session: SavedSession) throws {
    try save(session, as: Self.sessionDocument)
  }

  public func loadSession() throws -> SavedSession? {
    try load(SavedSession.self, from: Self.sessionDocument)
  }

  public func saveSettings(_ settings: BrowserSettings) throws {
    try save(settings, as: Self.settingsDocument)
  }

  public func loadSettings() throws -> BrowserSettings {
    try load(BrowserSettings.self, from: Self.settingsDocument) ?? BrowserSettings()
  }

  /// Replaces the JSON document `name` with `value`.
  func save(_ value: some Encodable, as name: String) throws {
    let json = try JSONEncoder().encode(value)
    try connection.execute(
      "INSERT OR REPLACE INTO documents (name, json) VALUES (?, ?)",
      [.text(name), .blob(json)]
    )
  }

  /// The JSON document `name`, or `nil` when there is none.
  func load<Value: Decodable>(_ type: Value.Type, from name: String) throws -> Value? {
    let rows = try connection.query("SELECT json FROM documents WHERE name = ?", [.text(name)])
    guard let row = rows.first else { return nil }

    return try JSONDecoder().decode(type, from: row.blob(at: 0))
  }
}
