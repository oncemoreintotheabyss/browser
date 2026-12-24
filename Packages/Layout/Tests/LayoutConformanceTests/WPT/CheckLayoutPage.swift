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
/// elements and the stylesheets it links to (read from the suite), its
/// images at their natural sizes (`CheckLayoutImages`), laid out
/// in an 800 by 600 viewport with Typesetting's fake measurer (Ahem's
/// numbers, which these pages use), and every element with a
/// `data-expected-*` or `data-offset-*` attribute checked as the script
/// would check it. The page is written for a browser that scripts, so it is
/// parsed and styled with scripting enabled, one value for both (`noscript`
/// hidden, `canvas` replaced).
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

  /// Whether an attribute is one of the page's checks.
  static func isCheck(_ attribute: String) -> Bool {
    attribute.hasPrefix("data-expected-") || attribute.hasPrefix("data-offset-")
  }

  /// The page checked, or why it is not run yet: it needs scripting when
  /// its markup has no checks or its scripts do more than check. A check
  /// this runner cannot make is a mismatch.
  func outcome() async throws -> CheckLayoutOutcome {
    let text = try String(contentsOf: file, encoding: .utf8)
    var document = DocumentTree()
    let root = document.parseDocument(text, isScriptingEnabled: true)
    let dom = document.dom
    let elements = dom.descendants(of: root).filter { dom.kind(of: $0) == .element }
    guard elements.contains(where: { dom.attributeNames(of: $0).contains(where: Self.isCheck) })
    else { return .notRunYet(.noChecks) }
    guard CheckLayoutScripts(dom: dom, root: root).onlyCheck else { return .notRunYet(.scripted) }
    return .checked(mismatches: await mismatches(in: dom, root: root, elements: elements))
  }

  /// The mismatches, as `element attribute: expected, got`; empty when
  /// every check holds.
  private func mismatches(in dom: DOMTree, root: NodeID, elements: [NodeID]) async -> [String] {
    let loader = SuiteStylesheetLoader(file: file, suiteRoot: suiteRoot)
    let author = await DocumentStylesheets.authorStylesheets(
      in: dom, document: root, loader: loader)
    let measurer = FixedWidthTextMeasurer()
    var styled = StyleResolver(
      stylesheets: [.userAgentHTML] + author,
      environment: MediaEnvironment(width: 800, height: 600, scripting: .enabled),
      textMeasurer: measurer
    ).style(dom, document: root)
    CheckLayoutImages(file: file, suiteRoot: suiteRoot).load(into: &styled, dom: dom)
    let fragments = DocumentLayout(
      viewport: Size(width: 800, height: 600), textMeasurer: measurer,
      isQuirksMode: dom.mode(of: root) == .quirks
    )
    .fragmentTree(for: styled.tree)
    let boxes = PlacedBoxes(fragments: fragments, styled: styled)
    var result: [String] = []
    for element in elements {
      for attribute in dom.attributeNames(of: element) where Self.isCheck(attribute) {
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
