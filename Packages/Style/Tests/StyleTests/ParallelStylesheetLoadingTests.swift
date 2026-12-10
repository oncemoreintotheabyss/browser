import DocumentParser
import Foundation
import Style
import Testing

/// A document's linked stylesheets are fetched at once, not one after
/// another, and still apply in tree order.
struct ParallelStylesheetLoadingTests {
  /// How many loads are under way at once, at most.
  actor LoadCounter {
    private(set) var underWay = 0
    private(set) var mostAtOnce = 0

    func begin() {
      underWay += 1
      mostAtOnce = max(mostAtOnce, underWay)
    }

    func end() {
      underWay -= 1
    }
  }

  /// Reads `Tests/Fixtures/Linked/` like `LinkedStylesheetTests`' loader,
  /// taking longer for a stylesheet the earlier it is linked, so loads
  /// finish in the reverse of tree order.
  struct SlowLoader: StylesheetLoading {
    let counter: LoadCounter

    func loadStylesheet(url: String, baseURL: String?) async -> FetchedStylesheet? {
      await counter.begin()
      let delays = [
        "first.css": 60, "layers.css": 40, "print.css": 20, "low.css": 30, "print-only.css": 10,
      ]
      try? await Task.sleep(for: .milliseconds(delays[url] ?? 1))
      await counter.end()
      return await LinkedStylesheetTests.FixtureLoader().loadStylesheet(url: url, baseURL: baseURL)
    }
  }

  private func sheets(loader: any StylesheetLoading) async throws -> [Stylesheet] {
    var document = DocumentTree()
    let root = document.parseDocument(try Fixtures.text("Linked/page.html"))
    return await DocumentStylesheets.authorStylesheets(
      in: document.dom, document: root, loader: loader)
  }

  @Test
  func linkedStylesheetsLoadAtOnce() async throws {
    let counter = LoadCounter()

    _ = try await sheets(loader: SlowLoader(counter: counter))

    #expect(await counter.mostAtOnce >= 3)
  }

  @Test
  func aStylesheetsImportsLoadAtOnce() async throws {
    let counter = LoadCounter()
    let text = try Fixtures.text("Linked/layers.css")

    _ = await Stylesheet.load(
      parsing: text, origin: .author, url: "layers.css", loader: SlowLoader(counter: counter))

    #expect(await counter.mostAtOnce >= 2)
  }

  @Test
  func importsThatFinishOutOfOrderStillTakeTheirRulesPlaces() async throws {
    let text = try Fixtures.text("Linked/layers.css")
    let slow = await Stylesheet.load(
      parsing: text, origin: .author, url: "layers.css",
      loader: SlowLoader(counter: LoadCounter()))

    let inTurn = await Stylesheet.load(
      parsing: text, origin: .author, url: "layers.css",
      loader: LinkedStylesheetTests.FixtureLoader())

    #expect(slow == inTurn)
  }

  @Test
  func stylesheetsThatFinishOutOfOrderStillApplyInTreeOrder() async throws {
    let slow = try await sheets(loader: SlowLoader(counter: LoadCounter()))

    #expect(slow == (try await sheets(loader: LinkedStylesheetTests.FixtureLoader())))
  }
}
