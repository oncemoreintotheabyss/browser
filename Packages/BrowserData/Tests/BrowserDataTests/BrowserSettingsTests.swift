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

  @Test
  func `settings saved before the drawers had settings show everything, in color`() throws {
    let data = try fixture("settings-with-only-a-home-page")

    let settings = try JSONDecoder().decode(BrowserSettings.self, from: data)

    #expect(settings.drawers == DrawerSettings())
    #expect(settings.drawers.hiddenTabLayouts.isEmpty)
    #expect(settings.drawers.hiddenPageActions.isEmpty)
    #expect(settings.drawers.currentThumbnails == .color)
    #expect(settings.drawers.otherThumbnails == .color)
    #expect(settings.drawers.dimsOtherTabs)
    #expect(settings.drawers.unselectedActionColoring == .color)
    #expect(settings.drawers.selectedActionColoring == .color)
  }

  @Test
  func `drawer settings are read back as saved`() throws {
    let data = try fixture("settings-with-drawers")

    let drawers = try JSONDecoder().decode(BrowserSettings.self, from: data).drawers

    #expect(drawers.hiddenTabLayouts == ["portrait"])
    #expect(drawers.hiddenPageActions == ["flag", "readLater"])
    #expect(drawers.currentThumbnails == .color)
    #expect(drawers.otherThumbnails == .grayscale)
    #expect(!drawers.dimsOtherTabs)
    #expect(drawers.unselectedActionColoring == .blackAndWhite)
    #expect(drawers.selectedActionColoring == .system)
  }

  @Test
  func `drawer settings missing a setting read it as its default`() throws {
    let data = try fixture("settings-with-only-hidden-tab-layouts")

    let drawers = try JSONDecoder().decode(BrowserSettings.self, from: data).drawers

    #expect(drawers.hiddenTabLayouts == ["landscape"])
    #expect(drawers.dimsOtherTabs)
  }
}
