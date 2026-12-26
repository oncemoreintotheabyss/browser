import BrowserData
import Foundation
import Testing

/// Reader mode's font and size, kept in the settings.
struct ReaderSettingsTests {
  /// The settings in a JSON file in `Tests/Fixtures/`.
  private func settings(_ name: String) throws -> BrowserSettings {
    let url = URL(filePath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appending(components: "Fixtures", "\(name).json")
    return try JSONDecoder().decode(BrowserSettings.self, from: try Data(contentsOf: url))
  }

  @Test
  func `settings saved before Reader mode had any read a serif font at its own size`() throws {
    let reader = try settings("settings-with-only-a-home-page").reader

    #expect(reader.font == .serif)
    #expect(reader.zoom == 1)
  }

  @Test
  func `the font and the size are read back as saved`() throws {
    let reader = try settings("settings-with-reader").reader

    #expect(reader == ReaderSettings(font: .sansSerif, zoom: 1.25))
  }

  @Test
  func `a missing size reads as the default`() throws {
    let reader = try settings("settings-with-only-a-reader-font").reader

    #expect(reader == ReaderSettings(font: .sansSerif, zoom: 1))
  }

  @Test(arguments: StoreKind.allCases)
  func `a store keeps them`(kind: StoreKind) async throws {
    let settings = BrowserSettings(reader: ReaderSettings(font: .sansSerif, zoom: 1.5))

    try await kind.withStore { store in
      try await store.saveSettings(settings)

      #expect(try await store.loadSettings() == settings)
    }
  }
}
