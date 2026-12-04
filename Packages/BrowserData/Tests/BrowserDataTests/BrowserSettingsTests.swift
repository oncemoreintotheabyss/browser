import BrowserData
import Foundation
import Testing

struct BrowserSettingsTests {
  /// A JSON file in `Tests/Fixtures/`.
  private func fixture(_ name: String) throws -> Data {
    let url = URL(filePath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appending(components: "Fixtures", "\(name).json")
    return try Data(contentsOf: url)
  }

  @Test
  func `settings saved before a setting existed read it as its default`() throws {
    let data = try fixture("settings-with-only-a-home-page")

    let settings = try JSONDecoder().decode(BrowserSettings.self, from: data)

    #expect(settings.homeURL == URL(string: "https://www.swift.org/"))
    #expect(settings.searchProvider == .duckDuckGo)
    #expect(settings.restoresLastSession)
  }

  @Test
  func `a home page saved as none stays none`() throws {
    let data = try fixture("settings-with-no-home-page")

    let settings = try JSONDecoder().decode(BrowserSettings.self, from: data)

    #expect(settings.homeURL == nil)
    #expect(settings.searchProvider == .bing)
    #expect(!settings.restoresLastSession)
  }
}
