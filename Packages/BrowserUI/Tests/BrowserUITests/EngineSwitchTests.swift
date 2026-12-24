import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

/// Switching the selected tab to the next engine, as Control-Option-Command-S does.
@MainActor
struct EngineSwitchTests {
  let url = URL(string: "https://example.com/")!

  @Test
  func `the selected tab switches to the next engine and keeps its address`() throws {
    let window = BrowserWindowViewModel(
      engines: [FakeEngine(), HelloEngine()], searchProvider: .example)
    let tab = try #require(window.openTab(loading: url))

    window.switchToNextEngine()

    #expect(tab.engineName == "Hello")
    #expect(tab.addressText == "https://example.com/")
  }

  @Test
  func `after the last engine comes the first`() throws {
    let window = BrowserWindowViewModel(
      engines: [FakeEngine(), HelloEngine()], searchProvider: .example)
    let tab = try #require(window.openTab(engine: HelloEngine(), loading: url))

    window.switchToNextEngine()

    #expect(tab.engineName == "Fake")
  }

  @Test
  func `the next engine is named for the menu`() throws {
    let window = BrowserWindowViewModel(
      engines: [FakeEngine(), HelloEngine()], searchProvider: .example)
    _ = try #require(window.openTab(loading: url))

    #expect(window.nextEngine?.name == "Hello")
  }

  @Test
  func `with one engine there is nothing to switch to`() throws {
    let window = BrowserWindowViewModel(engines: [FakeEngine()], searchProvider: .example)
    let tab = try #require(window.openTab(loading: url))

    window.switchToNextEngine()

    #expect(window.nextEngine == nil)
    #expect(tab.engineName == "Fake")
  }
}
