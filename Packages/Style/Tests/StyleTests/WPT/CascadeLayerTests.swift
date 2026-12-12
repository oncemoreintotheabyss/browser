import DOM
import DocumentParser
import Foundation
import Style
import StyleOutput
import Testing

/// The web-platform-tests files of `css/css-cascade` that keep their cases
/// as data, run from the pinned checkout under the ratchet: each case is a
/// stylesheet (and for one file a `style` attribute) after which an
/// element must be green.
///
/// - `layer-basic.html` and `layer-important.html`: every `target` element
///   must have `color: rgb(0, 128, 0)`.
/// - `layer-vs-inline-style.html`: `#target` with the case's `inlineStyle`
///   as its `style` attribute must have a green background.
///
/// Each file's page is parsed by `DocumentParser`; the case's stylesheet is
/// added after the page's own, as the file's script does.
struct CascadeLayerTests {
  static let folder = "css/css-cascade"

  static let files = ["layer-basic.html", "layer-important.html", "layer-vs-inline-style.html"]

  @Test
  func cascadeLayerFilesMatchExpectedFailures() throws {
    var results: [String: [(name: String, failed: Bool)]] = [:]
    for file in ["layer-basic.html", "layer-important.html"] {
      results["\(Self.folder)/\(file)"] = try Self.run(file) { styled, dom in
        dom.descendants(of: styled.document).filter { dom.localName(of: $0) == "target" }
          .allSatisfy { Self.color(of: $0, in: styled.styled, property: .color) == Self.green }
      }
    }
    results["\(Self.folder)/layer-vs-inline-style.html"] = try Self.run(
      "layer-vs-inline-style.html", inlineStyleID: "target"
    ) { styled, dom in
      guard let target = dom.element(withID: "target", in: styled.document) else { return false }
      return Self.color(of: target, in: styled.styled, property: .backgroundColor) == Self.green
    }
    let cases = results.values.flatMap(\.self)
    print("wpt/\(Self.folder)/layer-*: \(cases.count { !$0.failed }) / \(cases.count) passing")
    #expect(Set(results.keys) == Set(Self.files.map { "\(Self.folder)/\($0)" }))
    try WPTRow.cascade.report(results)
    try ConformanceRatchet.check(results)
  }

  static let green = AbsoluteColor(red: 0, green: 128.0 / 255, blue: 0, alpha: 1)

  static func color(of element: NodeID, in styled: StyledDocument, property: StyleProperty)
    -> AbsoluteColor?
  {
    guard let style = styled.style(of: element) else { return nil }
    let color = property == .color ? StyleColor.absolute(style.color) : style.backgroundColor
    return color.resolved(currentColor: style.color)
  }

  struct Styled {
    var styled: StyledDocument
    var document: NodeID
  }

  /// Runs every case of `file`: its `testCases` array of `title`, `style`,
  /// and optionally `inlineStyle`.
  static func run(
    _ file: String,
    inlineStyleID: String? = nil,
    passes: (Styled, DOMTree) -> Bool
  ) throws -> [(name: String, failed: Bool)] {
    let url = ConformanceRatchet.suite.appending(path: "\(folder)/\(file)")
    let html = try String(contentsOf: url, encoding: .utf8)
    var page = DocumentTree()
    let document = page.parseDocument(html)
    let script = page.dom.descendants(of: document)
      .filter { page.dom.localName(of: $0) == "script" }
      .compactMap { page.dom.textContent(of: $0) }
      .joined(separator: "\n")
    let pageSheets = DocumentStylesheets.authorStylesheets(in: page.dom, document: document)
    return try ScriptObjectList.read("testCases", in: script).map { testCase in
      var dom = page.dom
      if let inlineStyleID, let inline = testCase["inlineStyle"],
        let element = dom.element(withID: inlineStyleID, in: document)
      {
        dom.setAttribute(Attribute(localName: "style", value: inline), on: element)
      }
      let sheets =
        [Stylesheet.userAgentHTML] + pageSheets
        + [Stylesheet(parsing: testCase["style"] ?? "", origin: .author)]
      let styled = StyleResolver(
        stylesheets: sheets, environment: MediaEnvironment(width: 800, height: 600)
      ).style(dom, document: document)
      return (testCase["title"] ?? "?", !passes(Styled(styled: styled, document: document), dom))
    }
  }
}
