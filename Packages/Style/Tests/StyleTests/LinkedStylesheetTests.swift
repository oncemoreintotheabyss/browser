import DocumentParser
import Foundation
import Style
import Synchronization
import Testing

/// Linked and imported stylesheets: `Tests/Fixtures/Linked/page.html`,
/// styled with a loader that reads the folder's files, and dumped to
/// `page.styled`.
struct LinkedStylesheetTests {
  /// A loader over `Tests/Fixtures/Linked/`: a URL is a path in the
  /// folder, resolved against the importing stylesheet's folder.
  struct FixtureLoader: StylesheetLoading {
    func loadStylesheet(url: String, baseURL: String?) async -> FetchedStylesheet? {
      let folder = baseURL.map { ($0 as NSString).deletingLastPathComponent } ?? ""
      let path = folder.isEmpty ? url : folder + "/" + url
      guard let text = try? Fixtures.text("Linked/\(path)") else { return nil }
      return FetchedStylesheet(url: path, text: text)
    }
  }

  @Test
  func linkedAndImportedStylesheetsApplyInOrder() async throws {
    var document = DocumentTree()
    let root = document.parseDocument(try Fixtures.text("Linked/page.html"))
    let styled = await StyleResolver.styleDocument(
      document.dom, document: root, environment: DocumentFixtureTests.environment,
      loader: FixtureLoader())
    try Fixtures.expectGolden(styled.dump(dom: document.dom), at: "Linked/page.styled")
  }

  /// The stylesheets a loader is asked for before any fetched one is read: the links
  /// `first.css`, `missing.css`, `print.css`, and `layers.css` (not the alternate, disabled,
  /// or `text/plain` ones), and the `style` element's import of `nested/inner.css`. Each is
  /// requested with no base URL, and the imports of fetched stylesheets with one.
  @Test
  func fetchesBeforeReadingAreCountedUpFront() async throws {
    var document = DocumentTree()
    let root = document.parseDocument(try Fixtures.text("Linked/page.html"))
    let loader = RecordingLoader()
    _ = await DocumentStylesheets.authorStylesheets(
      in: document.dom, document: root, loader: loader)
    let count = DocumentStylesheets.fetchCountBeforeReading(in: document.dom, document: root)
    #expect(count == 5)
    #expect(loader.requestsWithoutBase == count)
  }

  /// `FixtureLoader`, counting the requests that come with no base URL.
  final class RecordingLoader: StylesheetLoading, Sendable {
    private let count = Mutex(0)
    var requestsWithoutBase: Int { count.withLock { $0 } }

    func loadStylesheet(url: String, baseURL: String?) async -> FetchedStylesheet? {
      if baseURL == nil { count.withLock { $0 += 1 } }
      return await FixtureLoader().loadStylesheet(url: url, baseURL: baseURL)
    }
  }

  /// Without a loader, only `style` elements apply, and their `@import`s
  /// stay unloaded.
  @Test
  func withoutALoaderOnlyStyleElementsApply() throws {
    var document = DocumentTree()
    let root = document.parseDocument(try Fixtures.text("Linked/page.html"))
    let sheets = DocumentStylesheets.authorStylesheets(in: document.dom, document: root)
    #expect(sheets.count == 1)
    #expect(sheets.first?.imports.map(\.url) == ["nested/inner.css"])
  }
}
