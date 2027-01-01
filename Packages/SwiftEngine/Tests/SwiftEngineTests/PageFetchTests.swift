import DOM
import DisplayList
import DocumentLoader
import Fetch
import Foundation
import ScriptEngineInterface
import Testing
import Typesetting

@testable import SwiftEngine

/// A page's `fetch()` and `XMLHttpRequest` (`pages/fetches.html`), through the engine's
/// `Fetcher`.
@MainActor
@Suite struct PageFetchTests {
  private let network: FixtureNetwork
  private let page: SwiftPage

  init() {
    network = FixtureNetwork()
    page = Self.makePage(over: network)
  }

  private static func makePage(over network: FixtureNetwork) -> SwiftPage {
    let transport = FetchTransport(fetcher: Fetcher(network: network))
    let page = SwiftPage(
      fetcher: DocumentFetcher(transport: transport), textMeasurer: FixedWidthTextMeasurer())
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.visibleViewCount = 1
    return page
  }

  private func load(_ name: String = "fetches.html", in other: SwiftPage? = nil) async throws {
    let page = other ?? page
    let url = URL(string: FixtureTransport.url(name).serialized)!
    page.load(url)
    try await wait { !page.isLoading && page.currentURL == url && page.rendered != nil }
  }

  /// What the page's script noted on its `html` element.
  private func note(_ name: String, in live: LiveDocument? = nil) -> String? {
    guard let loaded = (live ?? page.live)?.loaded else { return nil }
    let dom = loaded.tree.dom
    return dom.descendants(of: loaded.document).lazy
      .compactMap { dom.attribute("data-" + name, of: $0) }.first
  }

  @Test func whatAPageFetchesIsShown() async throws {
    try await load()
    try await wait {
      guard let shown = page.document?.loaded else { return false }
      let dom = shown.tree.dom
      return dom.descendants(of: shown.document).contains {
        dom.attribute("id", of: $0) == "text" && dom.textContent(of: $0) == "Fetched text\n"
      }
    }
  }

  @Test func requestsAreAnsweredWhetherTheScriptWaitsOrNot() async throws {
    try await load()
    #expect(note("synchronous") == "Fetched text")
    try await wait { note("request") != nil }
    #expect(note("request") == "200 Fetched text")
  }

  @Test func anImageAScriptMakesSaysWhetherItLoaded() async throws {
    try await load()
    try await wait { note("image") == "loaded" && note("missing") == "failed" }
  }

  @Test func aPageReadsNeitherOtherSitesNorTheReadersFiles() async throws {
    try await load()
    try await wait { note("other") != nil && note("file") != nil }
    #expect(note("other") == "TypeError")
    #expect(note("file") == "TypeError")
  }

  /// Starts a `fetch()` and an `XMLHttpRequest` that the network holds, each noting its end.
  private func startHeldRequests(in live: LiveDocument) async throws {
    let script = """
      fetch("fetched.held.txt").finally(() => note("late", "answered"));
      const late = new XMLHttpRequest();
      late.onloadend = () => note("late-request", "answered");
      late.open("GET", "fetched.held.txt");
      late.send();
      """
    live.run {
      #expect(throws: Never.self) {
        try live.realm.runClassicScript(ScriptSource(text: script, url: "test.js"))
      }
    }
    try await wait { network.held.started == 2 }
  }

  @Test func navigatingCancelsWhatAPageStillFetches() async throws {
    try await load()
    let live = try #require(page.live)
    try await startHeldRequests(in: live)
    #expect(network.held.cancelled == 0)

    try await load("first.html")
    try await wait { network.held.cancelled == 2 }
    network.release()
    try await Task.sleep(for: .milliseconds(200))
    #expect(note("late", in: live) == nil)
    #expect(note("late-request", in: live) == nil)
  }

  @Test func closingTheTabCancelsWhatItsPageStillFetches() async throws {
    var closing: SwiftPage? = Self.makePage(over: network)
    try await load(in: closing)
    try await startHeldRequests(in: #require(closing?.live))
    weak let closed = closing

    closing = nil
    try await wait { network.held.cancelled == 2 }
    #expect(closed == nil)
  }

  @Test func aPageStillShownIsAnsweredLate() async throws {
    try await load()
    try await startHeldRequests(in: #require(page.live))
    network.release()
    try await wait { note("late") == "answered" && note("late-request") == "answered" }
  }

  @Test func answersWaitUntilThePageIsShown() {
    let tasks = PageTasks()
    var ran: [Int] = []
    tasks.run { ran.append(1) }
    tasks.run { ran.append(2) }
    #expect(ran.isEmpty)

    tasks.start { $0() }
    tasks.run { ran.append(3) }
    #expect(ran == [1, 2, 3])

    tasks.stop()
    tasks.run { ran.append(4) }
    #expect(ran == [1, 2, 3])
  }
}
