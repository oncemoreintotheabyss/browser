import DOM
import DocumentParser
import Style
import Testing

/// Whole documents styled: `Tests/Fixtures/Documents/`. Each `<name>.html`
/// is parsed by `DocumentParser`, styled with the user-agent stylesheet
/// and its own `style` elements in an 800 by 600 viewport, and dumped to
/// `<name>.styled`, which lists every element with its properties that are
/// not at their initial values.
///
/// To record the `.styled` file of a new fixture, run
/// `STYLE_RECORD_FIXTURES=1 script/test`, then check every value against
/// the specifications before committing it.
struct DocumentFixtureTests {
  static let environment = MediaEnvironment(width: 800, height: 600)

  @Test(arguments: Fixtures.names(in: "Documents", withExtension: "html"))
  func documentStylesToItsDump(name: String) throws {
    let (dom, styled) = try Self.style("Documents/\(name).html")
    try Fixtures.expectGolden(styled.dump(dom: dom), at: "Documents/\(name).styled")
  }

  @Test
  func fixturesExist() {
    #expect(!Fixtures.names(in: "Documents", withExtension: "html").isEmpty)
  }

  /// Parses and styles a fixture. A `<name>.user.css` beside it is a user
  /// stylesheet.
  static func style(
    _ path: String,
    environment: MediaEnvironment = environment
  ) throws -> (DOMTree, StyledDocument) {
    var document = DocumentTree()
    let root = document.parseDocument(try Fixtures.text(path))
    let userPath = path.replacingOccurrences(of: ".html", with: ".user.css")
    let user = (try? Fixtures.text(userPath)).map { Stylesheet(parsing: $0, origin: .user) }
    let styled = StyleResolver.styleDocument(
      document.dom,
      document: root,
      environment: environment,
      stylesheets: user.map { [$0] } ?? []
    )
    return (document.dom, styled)
  }
}
