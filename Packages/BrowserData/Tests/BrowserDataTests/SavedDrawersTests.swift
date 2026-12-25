import BrowserData
import Foundation
import Testing

/// How a window's drawers were left, kept in the session and the settings.
struct SavedDrawersTests {
  let drawers = SavedDrawers(
    isTabsDrawerOpen: true, isActionsDrawerOpen: false, isFlipped: true, tabsLayout: "portrait")

  /// A JSON file in `Tests/Fixtures/`.
  private func fixture(_ name: String) throws -> Data {
    let url = URL(filePath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appending(components: "Fixtures", "\(name).json")
    return try Data(contentsOf: url)
  }

  @Test(arguments: StoreKind.allCases)
  func `a window comes back with its drawers as they were left`(kind: StoreKind) async throws {
    let session = SavedSession(windows: [
      SavedWindow(
        tabs: [SavedTab(url: Examples.swift, title: "Swift", engineIdentifier: "test.Engine")],
        selectedTabIndex: 0,
        drawers: drawers
      )
    ])

    try await kind.withStore { store in
      try await store.saveSession(session)

      #expect(try await store.loadSession() == session)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `the settings keep how the drawers were last left`(kind: StoreKind) async throws {
    let settings = BrowserSettings(drawers: DrawerSettings(lastUsed: drawers))

    try await kind.withStore { store in
      try await store.saveSettings(settings)

      #expect(try await store.loadSettings().drawers.lastUsed == drawers)
    }
  }

  @Test
  func `a session saved before drawers were kept still loads, without them`() throws {
    let data = try fixture("session-saved-before-drawers")

    let session = try JSONDecoder().decode(SavedSession.self, from: data)

    #expect(session.windows.first?.tabs.map(\.title) == ["Swift"])
    #expect(session.windows.first?.drawers == nil)
  }

  @Test
  func `settings saved before drawers were kept still load, without them`() throws {
    let data = try fixture("settings-with-drawers")

    let settings = try JSONDecoder().decode(BrowserSettings.self, from: data)

    #expect(settings.drawers.hiddenTabLayouts == ["portrait"])
    #expect(settings.drawers.lastUsed == nil)
  }
}
