import DOM
import DocumentParser
import PageStyle
import Style
import Testing

/// Stylesheets loaded once and applied to the document as a script changes it
/// (`Tests/Fixtures/Linked/twice.html`).
struct LoadedStylesheetsTests {
  private var tree = DocumentTree()
  private let document: NodeID
  private let loader = LinkedStylesheetTests.RecordingLoader()

  init() throws {
    document = tree.parseDocument(try Fixtures.text("Linked/twice.html"))
  }

  private func load() async -> LoadedStylesheets {
    await DocumentStylesheets.load(in: tree.dom, document: document, loader: loader)
  }

  private func element(_ name: String) throws -> NodeID {
    try #require(tree.dom.elements(withTagName: name, in: document).first)
  }

  @Test func aStylesheetTheDocumentHasTwiceIsLoadedOnce() async {
    _ = await load()
    #expect(loader.requestsWithoutBase == 1)
    #expect(DocumentStylesheets.fetchCountBeforeReading(in: tree.dom, document: document) == 1)
  }

  @Test func scriptsReadTheStyleOfLoadedStylesheets() async throws {
    let paragraph = try element("p")
    let computedStyle = PageComputedStyle(environment: MediaEnvironment(width: 800, height: 600))
    func value(_ property: String) -> String {
      computedStyle.propertyValue(property, of: paragraph, pseudoElement: nil, in: tree)
    }
    #expect(value("margin-top") == "16px")
    computedStyle.stylesheets = await load()

    #expect(value("margin-top") == "3px")
    #expect(value("color") == "rgb(0, 0, 2)")
  }

  @Test mutating func whatIsLoadedFollowsTheDocument() async throws {
    let loaded = await load()
    let computedStyle = PageComputedStyle(environment: MediaEnvironment(width: 800, height: 600))
    computedStyle.stylesheets = loaded
    let paragraph = try element("p")
    let link = try element("link")
    let head = try element("head")

    // After the `style` element, the linked stylesheet wins.
    try tree.dom.append(link, to: head)
    #expect(
      computedStyle.propertyValue("color", of: paragraph, pseudoElement: nil, in: tree)
        == "rgb(0, 0, 1)")
    try tree.dom.remove(link)
    #expect(
      computedStyle.propertyValue("margin-top", of: paragraph, pseudoElement: nil, in: tree)
        == "16px")
  }
}
