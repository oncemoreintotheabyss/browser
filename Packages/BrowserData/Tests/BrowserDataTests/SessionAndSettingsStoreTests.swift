import BrowserData
import Foundation
import Testing

struct SessionAndSettingsStoreTests {
  let session = SavedSession(windows: [
    SavedWindow(
      tabs: [
        SavedTab(url: Examples.swift, title: "Swift", engineIdentifier: "test.Engine"),
        SavedTab(url: nil, title: "", engineIdentifier: "test.OtherEngine"),
      ],
      selectedTabIndex: 1
    ),
    SavedWindow(
      tabs: [SavedTab(url: Examples.example, title: "Example", engineIdentifier: "test.Engine")],
      selectedTabIndex: 0
    ),
  ])

  @Test(arguments: StoreKind.allCases)
  func `there is no session until one is saved`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let session = try await store.loadSession()

      #expect(session == nil)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `a saved session comes back with its windows and tabs in order`(kind: StoreKind)
    async throws
  {
    try await kind.withStore { store in
      try await store.saveSession(SavedSession(windows: []))
      try await store.saveSession(session)

      #expect(try await store.loadSession() == session)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `settings are the defaults until some are saved`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let settings = try await store.loadSettings()

      #expect(settings == BrowserSettings())
      #expect(settings.homeURL == URL(string: "https://example.com/"))
      #expect(settings.searchProvider == .duckDuckGo)
      #expect(settings.restoresLastSession)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `saved settings come back as they were`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let settings = BrowserSettings(
        homeURL: nil,
        searchProvider: .braveSearch,
        restoresLastSession: false
      )

      try await store.saveSettings(settings)

      #expect(try await store.loadSettings() == settings)
    }
  }
}
