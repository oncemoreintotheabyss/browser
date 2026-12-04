extension InMemoryBrowserDataStore: SessionStore, SettingsStore {
  public func saveSession(_ session: SavedSession) {
    self.session = session
  }

  public func loadSession() -> SavedSession? {
    session
  }

  public func saveSettings(_ settings: BrowserSettings) {
    self.settings = settings
  }

  public func loadSettings() -> BrowserSettings {
    settings ?? BrowserSettings()
  }
}
