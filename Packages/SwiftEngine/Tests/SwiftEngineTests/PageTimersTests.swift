import DOM
import DisplayList
import Foundation
import ScriptEngineInterface
import Testing
import Typesetting

@testable import SwiftEngine

/// A page's `setTimeout()` and `setInterval()` (`pages/timers.html`).
@MainActor
@Suite struct PageTimersTests {
  private let page: SwiftPage

  init() {
    page = Self.page()
  }

  private static func page() -> SwiftPage {
    let page = SwiftPage(
      fetcher: DocumentFetcher(transport: FixtureTransport()),
      textMeasurer: FixedWidthTextMeasurer())
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.visibleViewCount = 1
    return page
  }

  private func load(_ name: String = "timers.html") async throws {
    let url = URL(string: FixtureTransport.url(name).serialized)!
    page.load(url)
    try await wait { !page.isLoading && page.currentURL == url && page.rendered != nil }
  }

  private func run(_ script: String, in live: LiveDocument? = nil) {
    guard let live = live ?? page.live else {
      Issue.record("The page has no scripts")
      return
    }
    live.run {
      do {
        try live.realm.runClassicScript(ScriptSource(text: script, url: "test.js"))
      } catch {
        Issue.record(error)
      }
    }
  }

  /// What `expression` evaluates to, as text, which it reaches the test as through the document.
  private func read(_ expression: String, in live: LiveDocument? = nil) -> String {
    run("document.documentElement.setAttribute('data-read', \(expression))", in: live)
    guard let loaded = (live ?? page.live)?.loaded else { return "" }
    let dom = loaded.tree.dom
    return dom.descendants(of: loaded.document).lazy
      .compactMap { dom.attribute("data-read", of: $0) }.first ?? ""
  }

  private func number(_ expression: String) -> Double {
    Double(read(expression)) ?? -1
  }

  @Test func whatATimerChangesIsShown() async throws {
    try await load()
    try await wait {
      guard let loaded = page.document?.loaded else { return false }
      let dom = loaded.tree.dom
      return dom.descendants(of: loaded.document).contains { dom.textContent(of: $0) == "Changed" }
    }
  }

  @Test func nestedTimersGetTheirLeastDelay() async throws {
    try await load()
    run("nest()")
    try await wait { number("count") > 20 }
    #expect(number("fastest") >= 4)
  }

  @Test func aClearedTimerDoesNotFire() async throws {
    try await load()
    run("let fired = 0; const id = setInterval(() => { fired += 1; clearInterval(id); }, 1)")
    run("let cleared = true; clearTimeout(setTimeout(() => { cleared = false; }, 1))")
    run("let later = false; setTimeout(() => { later = true; }, 50)")
    try await wait { read("later") == "true" }
    #expect(read("fired + ' ' + cleared") == "1 true")
  }

  @Test func aFastRepeatingTimerIsShownAtTheRateAndThePageStillAnswers() async throws {
    try await load()
    let shown = page.renderer.shownCount
    let clock = ContinuousClock()
    let start = clock.now
    run("let ticks = 0; setInterval(() => { ticks += 1; note.textContent = ticks; }, 0)")
    try await Task.sleep(for: .milliseconds(500))
    // Longer if the machine is so busy that the page was not shown at all.
    try await wait { page.renderer.shownCount > shown }
    let most = Int((clock.now - start) / SwiftPage.changeInterval) + 2
    let count = page.renderer.shownCount - shown
    #expect(count > 0 && count <= most)
    #expect(number("ticks") > Double(count))

    page.pressSelection(at: Point(x: 10, y: 20), clickCount: 1, extending: false)
    #expect(page.selectionAnchor != nil)
  }

  @Test func aHiddenPagesTimersFireTogetherOnceASecond() async throws {
    try await load()
    page.visibleViewCount = 0
    let clock = ContinuousClock()
    let start = clock.now
    run("let ticks = 0; setInterval(() => { ticks += 1; }, 10)")
    try await Task.sleep(for: .milliseconds(500))
    // One for each second that has passed, however late the test itself was woken.
    let most = (clock.now - start) / PageTimers.hiddenInterval + 2
    #expect(number("ticks") <= most)
    page.visibleViewCount = 1
    try await wait { number("ticks") > 5 }
  }

  @Test func aPageNavigatedAwayFromStopsItsTimers() async throws {
    try await load()
    let old = try #require(page.live)
    run("nest()")
    try await wait { number("count") > 2 }
    try await load("second.html")
    let count = read("count", in: old)
    try await Task.sleep(for: .milliseconds(50))
    #expect(read("count", in: old) == count)
    run("setTimeout(() => { count = -1; }, 0)", in: old)
    try await Task.sleep(for: .milliseconds(20))
    #expect(read("count", in: old) == count)
  }

  @Test func aClosedPageIsFreedWithItsTimers() async throws {
    weak var closed: LiveDocument?
    weak var realm: AnyObject?
    do {
      let page = Self.page()
      page.load(URL(string: FixtureTransport.url("timers.html").serialized)!)
      try await wait { !page.isLoading && page.live != nil }
      closed = page.live
      realm = page.live?.realm as AnyObject?
      run("nest(); setInterval(() => {}, 5)", in: page.live)
      try await Task.sleep(for: .milliseconds(30))
    }
    try await wait { closed == nil && realm == nil }
  }

  @Test func aTimerThatStopsItsPageIsTheLast() async throws {
    let timers = PageTimers()
    timers.isShowing = true
    var fired = 0
    timers.start { $0() }
    _ = timers.startTimer(timeout: 0, isRepeating: true) {
      fired += 1
      timers.stop()
    }
    try await wait { fired == 1 }
    try await Task.sleep(for: .milliseconds(30))
    #expect(fired == 1)
  }
}
