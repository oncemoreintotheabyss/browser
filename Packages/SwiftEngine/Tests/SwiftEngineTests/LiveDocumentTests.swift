import DOM
import DisplayList
import Foundation
import ScriptEngineInterface
import Testing
import Typesetting

@testable import SwiftEngine

/// What a script changes once its page is shown is shown too (`pages/live.html`). The tests
/// run scripts as the page's own tasks will.
@MainActor
@Suite struct LiveDocumentTests {
  private let transport = ListingTransport()
  private let page: SwiftPage

  init() {
    page = SwiftPage(
      fetcher: DocumentFetcher(transport: transport), textMeasurer: FixedWidthTextMeasurer())
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
  }

  private func load(_ name: String = "live.html") async throws {
    let url = URL(string: FixtureTransport.url(name).serialized)!
    page.load(url)
    try await wait { !page.isLoading && page.currentURL == url && page.rendered != nil }
  }

  private func run(_ script: String) throws {
    let live = try #require(page.live)
    live.run {
      #expect(throws: Never.self) {
        try live.realm.runClassicScript(ScriptSource(text: script, url: "test.js"))
      }
    }
  }

  private func settle() async throws {
    try await wait { page.changes == nil && !page.isLoading }
  }

  private func text(of id: String) -> String? {
    guard let loaded = page.document?.loaded else { return nil }
    let dom = loaded.tree.dom
    let element = dom.descendants(of: loaded.document).first { dom.attribute("id", of: $0) == id }
    return element.flatMap { dom.textContent(of: $0) }
  }

  @Test func manyChangesInOneTaskAreShownOnce() async throws {
    try await load()
    let shown = page.renderer.shownCount
    try run("for (let i = 0; i < 1000; i += 1) { box.style.height = (200 + i) + 'px'; }")
    try await settle()

    #expect(page.renderer.shownCount == shown + 1)
    #expect((page.rendered?.contentSize.height ?? 0) > 1199)
  }

  @Test func aTaskThatChangesNothingShowsNothingAgain() async throws {
    try await load()
    let shown = page.renderer.shownCount
    try run("getComputedStyle(box).height")

    #expect(page.changes == nil)
    #expect(page.renderer.shownCount == shown)
  }

  @Test func changesMadeWhileOneIsShownAreShownNext() async throws {
    try await load()
    try run("note.textContent = 'first'")
    try await wait { page.renderer.preparationCount > 1 }
    try run("note.textContent = 'second'")
    try await settle()

    #expect(text(of: "note") == "second")
  }

  @Test func aPageThatNeverStopsChangingIsShownAtTheRateAndStillAnswers() async throws {
    try await load()
    let shown = page.renderer.shownCount
    let clock = ContinuousClock()
    let start = clock.now
    var tasks = 0
    // For long enough that the page is shown at all, however busy the machine is.
    while clock.now - start < .milliseconds(500) || page.renderer.shownCount == shown {
      try run("note.textContent = 'change \(tasks)'")
      tasks += 1
      try await Task.sleep(for: .milliseconds(1))
    }
    let most = Int((clock.now - start) / SwiftPage.changeInterval) + 2
    let count = page.renderer.shownCount - shown
    #expect(count > 0 && count <= most)
    #expect(tasks > count)

    // The reader's press is answered while the page goes on changing.
    page.pressSelection(at: Point(x: 10, y: 20), clickCount: 1, extending: false)
    #expect(page.selectionAnchor != nil)
    try await settle()
    #expect(text(of: "note") == "change \(tasks - 1)")
  }

  @Test func theTitleFollows() async throws {
    try await load()
    try run("document.querySelector('title').textContent = 'Changed'")
    try await settle()

    #expect(page.title == "Changed")
  }

  @Test func anInsertedImageIsFetchedAndTheOthersAreNotAgain() async throws {
    try await load()
    try run(
      """
      const added = document.createElement("img");
      added.src = "icon-32.png";
      document.body.append(added);
      """)
    try await wait { page.rendered?.images.count == 2 }

    #expect(transport.count(of: "colors-4x2.png") == 1)
    #expect(transport.count(of: "icon-32.png") == 1)
  }

  @Test func anInsertedStylesheetLinkApplies() async throws {
    try await load()
    try run(
      """
      const link = document.createElement("link");
      link.rel = "stylesheet";
      link.href = "tall.slow.css";
      box.removeAttribute("id");
      document.head.append(link);
      note.textContent = "Shown before the stylesheet.";
      """)
    try await wait { text(of: "note") == "Shown before the stylesheet." }
    try await wait { (page.rendered?.contentSize.height ?? 0) >= 2000 }

    #expect(!page.isLoading)
  }

  @Test func aSelectionInWhatAScriptRemovesIsGone() async throws {
    try await load()
    page.selectAll()
    #expect(!page.selectedText.isEmpty)
    try run("document.body.textContent = ''")
    try await settle()
    #expect(page.selectedText.isEmpty)

    try run("document.body.textContent = 'A long line of text'")
    try await settle()
    page.pressSelection(at: Point(x: 30, y: 12), clickCount: 3, extending: false)
    try run("document.body.firstChild.data = 'A'")
    try await settle()
    #expect(page.selectedText.count <= 1)
  }

  @Test func scriptsReadTheStyleOfTheViewportAsItIs() async throws {
    try await load()
    page.viewportDidChange(to: Size(width: 400, height: 600), scale: 1)
    try run("note.textContent = getComputedStyle(box).color")
    try await settle()

    #expect(text(of: "note") == "rgb(0, 0, 0)")
  }

  @Test func aPageNavigatedAwayFromShowsNothingMore() async throws {
    try await load()
    let old = try #require(page.live)
    try await load("second.html")
    let shown = page.renderer.shownCount
    old.run { try? old.realm.runClassicScript(ScriptSource(text: "box.remove()", url: "test.js")) }

    #expect(page.changes == nil)
    #expect(page.renderer.shownCount == shown)
    #expect(page.live == nil)
  }

  @Test func aClosedPageIsFreedWithItsScripts() async throws {
    weak var closed: LiveDocument?
    do {
      let page = SwiftPage(
        fetcher: DocumentFetcher(transport: FixtureTransport()),
        textMeasurer: FixedWidthTextMeasurer())
      page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
      page.load(URL(string: FixtureTransport.url("live.html").serialized)!)
      try await wait { !page.isLoading && page.live != nil }
      closed = page.live
      try? page.live?.realm.runClassicScript(
        ScriptSource(text: "note.textContent = 'x'", url: "test.js"))
      page.scriptTaskEnded()
    }
    try await wait { closed == nil }
  }
}
