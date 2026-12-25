import BrowserData
import Foundation
import Testing

@testable import BrowserUI

@MainActor
struct BrowserModelTests {
  let store = InMemoryBrowserDataStore()
  let swift = URL(string: "https://www.swift.org/")!
  let example = URL(string: "https://example.com/")!

  private func makeModel(homeURLOverride: URL? = nil) -> BrowserModel {
    BrowserModel(
      engines: [FakeEngine(), HelloEngine()],
      store: store,
      homeURLOverride: homeURLOverride,
      sessionSaveDelay: .milliseconds(10)
    )
  }

  private func savedSession(_ urls: [URL]...) -> SavedSession {
    SavedSession(
      windows: urls.map { urls in
        SavedWindow(
          tabs: urls.map {
            SavedTab(url: $0, title: "", engineIdentifier: "test.BrowserUI.FakeEngine")
          },
          selectedTabIndex: 0
        )
      })
  }

  @Test
  func `with nothing saved, a window opens one tab at the home page`() async {
    let model = makeModel()
    await model.load()

    let window = model.openWindow()

    #expect(window.tabs.map(\.addressText) == ["https://example.com/"])
    #expect(model.takeWindowsToOpen() == 0)
  }

  @Test
  func `the saved windows are restored, one per window, the first asking for the rest`() async {
    await store.saveSession(savedSession([swift, example], [example]))
    let model = makeModel()
    await model.load()

    let first = model.openWindow()
    let windowsToOpen = model.takeWindowsToOpen()
    let second = model.openWindow()
    let third = model.openWindow()

    #expect(first.tabs.map(\.addressText) == [swift.absoluteString, example.absoluteString])
    #expect(windowsToOpen == 1)
    #expect(model.takeWindowsToOpen() == 0)
    #expect(second.tabs.map(\.addressText) == [example.absoluteString])
    #expect(third.tabs.map(\.addressText) == ["https://example.com/"])
  }

  @Test
  func `the session is not restored when the setting says not to`() async {
    await store.saveSession(savedSession([swift]))
    await store.saveSettings(BrowserSettings(homeURL: example, restoresLastSession: false))
    let model = makeModel()
    await model.load()

    let window = model.openWindow()

    #expect(window.tabs.map(\.addressText) == [example.absoluteString])
  }

  @Test
  func `a home page given at launch wins over the setting and the session`() async {
    await store.saveSession(savedSession([swift]))
    let override = URL(string: "https://override.example/")!
    let model = makeModel(homeURLOverride: override)
    await model.load()

    let window = model.openWindow()

    #expect(window.tabs.map(\.addressText) == [override.absoluteString])
  }

  @Test
  func `the windows are saved once they stop changing`() async throws {
    let model = makeModel()
    await model.load()
    let window = model.openWindow()

    let tab = try #require(window.openTab(loading: swift))
    let saved = await eventually {
      await store.loadSession()?.windows.first?.tabs.map(\.url) == [example, swift]
    }
    model.closeWindow(window)
    let savedAfterClosing = await eventually { await store.loadSession()?.windows.isEmpty == true }

    #expect(saved)
    #expect(savedAfterClosing)
    #expect(tab.addressText == swift.absoluteString)
  }

  @Test
  func `a new window's drawers start as the last ones changed were left`() async {
    let model = makeModel()
    await model.load()
    let first = model.openWindow()
    let second = model.openWindow()

    first.drawers.toggle(.actions)
    first.drawers.tabsLayout = .portrait
    let third = model.openWindow()

    #expect(third.drawers.saved == first.drawers.saved)
    #expect(second.drawers.isOpen(.actions))

    let saved = await eventually {
      await store.loadSettings().drawers.lastUsed == first.drawers.saved
    }
    let nextLaunch = makeModel()
    await nextLaunch.load()

    #expect(saved)
    #expect(nextLaunch.openWindow().drawers.saved == first.drawers.saved)
  }

  @Test
  func `each restored window's drawers come back as that window left them`() async throws {
    let model = makeModel()
    await model.load()
    let first = model.openWindow()
    let second = model.openWindow()
    first.drawers.flip()
    second.drawers.toggle(.tabs)
    let expected = [first.drawers.saved, second.drawers.saved]
    let saved = await eventually {
      await store.loadSession()?.windows.compactMap(\.drawers) == expected
    }

    let nextLaunch = makeModel()
    await nextLaunch.load()
    let restored = [nextLaunch.openWindow(), nextLaunch.openWindow()]

    #expect(saved)
    #expect(restored.map(\.drawers.saved) == expected)
  }

  @Test
  func `new settings reach open windows and are saved`() async {
    let model = makeModel()
    await model.load()
    let window = model.openWindow()
    let settings = BrowserSettings(
      homeURL: swift, searchProvider: .bing, restoresLastSession: false)

    model.updateSettings(settings)
    let saved = await eventually { await store.loadSettings() == settings }

    #expect(saved)
    #expect(window.searchProvider == .bing)
    #expect(model.homeURL == swift)
  }
}
