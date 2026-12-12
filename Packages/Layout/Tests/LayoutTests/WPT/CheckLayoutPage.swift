import DOM
import DisplayList
import DocumentParser
import Foundation
import Layout
import Style
import StyleOutput
import Typesetting

/// A web-platform-tests page that checks its layout with
/// `/resources/check-layout-th.js`: parsed, styled with its `style`
/// elements and the stylesheets it links to (read from the suite), laid out
/// in an 800 by 600 viewport with Typesetting's fake measurer (Ahem's
/// numbers, which these pages use), and every element with a
/// `data-expected-*` or `data-offset-*` attribute checked as the script
/// would check it.
struct CheckLayoutPage {
  /// The attributes the script checks that this runner checks too.
  static let checkedAttributes = [
    "data-expected-width", "data-expected-height", "data-offset-x", "data-offset-y",
    "data-expected-client-width", "data-expected-client-height",
    "data-expected-bounding-client-rect-width", "data-expected-bounding-client-rect-height",
  ]

  let file: URL
  let suiteRoot: URL

  /// Whether the page uses the script, and so has checks to run.
  static func usesCheckLayout(_ text: String) -> Bool {
    text.contains("check-layout-th.js")
  }

  /// The mismatches, as `element attribute: expected, got`; empty when
  /// every check holds. A check this runner cannot make is a mismatch.
  func mismatches() async throws -> [String] {
    let text = try String(contentsOf: file, encoding: .utf8)
    var document = DocumentTree()
    let root = document.parseDocument(text)
    let dom = document.dom
    let loader = SuiteStylesheetLoader(file: file, suiteRoot: suiteRoot)
    let author = await DocumentStylesheets.authorStylesheets(
      in: dom, document: root, loader: loader)
    let measurer = FixedWidthTextMeasurer()
    let styled = StyleResolver(
      stylesheets: [.userAgentHTML] + author,
      environment: MediaEnvironment(width: 800, height: 600),
      textMeasurer: measurer
    ).style(dom, document: root)
    let fragments = DocumentLayout(
      viewport: Size(width: 800, height: 600), textMeasurer: measurer,
      isQuirksMode: dom.mode(of: root) == .quirks
    )
    .fragmentTree(for: styled.tree)
    let boxes = PlacedBoxes(fragments: fragments, styled: styled)
    var result: [String] = []
    for element in dom.descendants(of: root) where dom.kind(of: element) == .element {
      for attribute in dom.attributeNames(of: element)
      where attribute.hasPrefix("data-expected-") || attribute.hasPrefix("data-offset-") {
        guard let expected = dom.attribute(attribute, of: element).flatMap(Double.init) else {
          continue
        }
        let actual = boxes.value(attribute, of: element, in: dom)
        if actual.map({ abs($0.rounded() - expected) > 0.5 }) ?? true {
          result.append(
            "\(Self.describe(element, in: dom)) \(attribute): \(expected), got \(actual.map { "\($0)" } ?? "nothing")"
          )
        }
      }
    }
    return result
  }

  private static func describe(_ element: NodeID, in dom: DOMTree) -> String {
    let name = dom.localName(of: element) ?? "?"
    if let id = dom.attribute("id", of: element) { return "\(name)#\(id)" }
    if let className = dom.attribute("class", of: element) { return "\(name).\(className)" }
    return name
  }
}
