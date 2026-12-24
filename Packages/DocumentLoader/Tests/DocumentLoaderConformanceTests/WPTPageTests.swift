import ConformanceRunner
import DOM
import DocumentLoaderTestSupport
import Foundation
import Testing
import TextEncoding
import WebURL

@testable import DocumentLoader

/// web-platform-tests pages whose expectations are in their own markup, read with this
/// package's loader and parser:
///
/// - `html/syntax/charset/*.html` reftests. Each page has a paragraph `Test: ` followed by a
///   byte that is `ж` in windows-1251, and its `<meta charset="windows-1251">` sits somewhere
///   interesting. A `match` reference shows `ж` (the declaration takes effect), a `mismatch`
///   reference says it must not.
/// - `html/syntax/xmldecl/xmldecl-1.html` and `xmldecl-2.html`. Each `div`'s class is the
///   encoding the pages in its `iframe`s must get. Upstream also checks the first node of
///   some of them; only the encoding is compared here. `xmldecl-3.html`'s page comes from a
///   server that sends bytes slowly, which `FixtureNetwork` stands in for.
@Suite struct WPTPageTests {
  static let charsetFolder = "html/syntax/charset"

  /// The pages at the top of the charset folder that are reftests: those with a `<link rel>`.
  /// The rest report through JavaScript and are ported or reported as not run.
  static let reftests: [String] = {
    let folder = WPTDocument.folder.appending(path: charsetFolder)
    let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path())) ?? []
    return names.filter { $0.hasSuffix(".html") }.sorted().filter { name in
      (try? WPTDocument.load("\(charsetFolder)/\(name)")).flatMap(relation(of:)) != nil
    }
  }()

  /// The `rel` of the page's first `link`: `match` or `mismatch` in a reftest.
  static func relation(of loaded: LoadedDocument) -> String? {
    let dom = loaded.tree.dom
    let links = dom.elements(withTagName: "link", in: loaded.document)
    return links.lazy.compactMap { dom.attribute("rel", of: $0) }.first
  }

  /// A reftest is one test, named by its path.
  @Test(arguments: reftests)
  func charsetReftest(fileName: String) throws {
    let path = "\(Self.charsetFolder)/\(fileName)"
    let loaded = try WPTDocument.load(path)
    let dom = loaded.tree.dom
    let relation = try #require(Self.relation(of: loaded))
    let paragraphs = dom.elements(withTagName: "p", in: loaded.document)
    let test = paragraphs.compactMap { dom.textContent(of: $0) }.first { $0.hasPrefix("Test: ") }
    let tookEffect = test == "Test: ж"
    let outcome = WPTConformance.outcome(
      tookEffect == (relation == "match"), expected: "a \(relation) of its reference")
    try WPTConformance.checkPorted(path, outcomes: [(name: path, outcome: outcome)])
  }

  /// Pages that load each charset reftest in an `iframe` and check the frame's encoding and
  /// the character after `Test: `. A frame with no usable declaration takes its parent's
  /// encoding (step 6 of encoding sniffing) unless that is UTF-16, which a frame of
  /// `without-inheritance.html` does not inherit. Upstream asserts the inherited encoding only
  /// in `with-inheritance.html`.
  static let inheritingPage = "with-inheritance.html"
  static let inheritancePages = [inheritingPage, "without-inheritance.html"]

  @Test(arguments: inheritancePages)
  func inheritance(fileName: String) throws {
    let page = try WPTDocument.load("\(Self.charsetFolder)/\(fileName)")
    let inherited = fileName == Self.inheritingPage ? page.encoding : nil
    let dom = page.tree.dom
    let outcomes = try dom.elements(withTagName: "iframe", in: page.document).map { frame in
      let source = dom.attribute("src", of: frame) ?? ""
      let child = try WPTDocument.load(
        "\(Self.charsetFolder)/\(source)", parent: ParentDocument(page))
      let passed = Self.framePasses(child, parent: inherited)
      return (name: "Check \(source)", outcome: WPTConformance.outcome(passed))
    }
    #expect(outcomes.count > 20)
    try WPTConformance.checkPorted("\(Self.charsetFolder)/\(fileName)", outcomes: outcomes)
  }

  /// Upstream's assertions: a `match` frame is windows-1251 and reads `ж`; a `mismatch` frame
  /// is its parent's windows-1253 and reads `ζ`, or with no parent to inherit, is not
  /// windows-1251 and does not read `ж`.
  static func framePasses(_ child: LoadedDocument, parent: Encoding?) -> Bool {
    let dom = child.tree.dom
    let root = dom.elements(withTagName: "html", in: child.document).first
    let content = root.flatMap { dom.textContent(of: $0) } ?? ""
    let character = content.firstRange(of: "Test: ").flatMap { content[$0.upperBound...].first }
    switch relation(of: child) {
    case "match":
      return child.encoding == .windows1251 && character == "ж"
    case "mismatch" where parent != nil:
      return child.encoding == parent && character == "ζ"
    case "mismatch":
      return child.encoding != .windows1251 && character != "ж"
    default:
      return false
    }
  }

  static let declarationPages = ["xmldecl-1.html", "xmldecl-2.html"]

  @Test(arguments: declarationPages)
  func xmlDeclarations(fileName: String) throws {
    let path = "html/syntax/xmldecl/\(fileName)"
    let page = try WPTDocument.load(path)
    let dom = page.tree.dom
    var outcomes: [(name: String, outcome: Outcome)] = []
    for division in dom.elements(withTagName: "div", in: page.document) {
      let expectation = dom.attribute("class", of: division) ?? ""
      for frame in dom.elements(withTagName: "iframe", in: division) {
        let source = dom.attribute("src", of: frame) ?? ""
        let loaded = try? WPTDocument.load("html/syntax/xmldecl/\(source)")
        let passed = loaded != nil && loaded?.encoding == Encoding(label: expectation)
        let fileName = source.split(separator: "/").last.map(String.init) ?? source
        outcomes.append(
          (
            name: "Check encoding \(expectation), \(fileName)",
            outcome: WPTConformance.outcome(passed, expected: expectation)
          ))
      }
    }
    #expect(outcomes.count > 10)
    try WPTConformance.checkPorted(path, outcomes: outcomes)
  }

  /// The page `xmldecl-3.html` frames, `support/trickle.py`: an XML declaration sent one byte
  /// at a time before its `>`, then the rest. Ported to `Tests/Fixtures/Responses/` and sent
  /// the same way by `FixtureNetwork`.
  static let trickledPage = "xmldecl-3.html"

  @Test func trickledXMLDeclaration() async throws {
    let url = try #require(WebURL("https://example.test/xmldecl-trickle.htm"))
    let loaded = try await DocumentLoader(transport: FixtureNetwork.transport).load(url)
    let outcome = WPTConformance.outcome(
      loaded.encoding == .windows1251, expected: "windows-1251")
    try WPTConformance.checkPorted(
      "html/syntax/xmldecl/\(Self.trickledPage)",
      outcomes: [(name: "Check encoding windows-1251, trickle.py", outcome: outcome)])
  }
}
