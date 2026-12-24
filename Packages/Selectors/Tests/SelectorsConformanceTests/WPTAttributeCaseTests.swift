import DOM
import Foundation
import Infra
import Selectors
import SelectorsTestSupport
import Testing

/// web-platform-tests `css/selectors/attribute-selectors/attribute-case/`,
/// run from the pinned checkout: the three tests there keep their cases as
/// array literals, which ``ScriptValue`` reads, and what their scripts then
/// do with each case is done here against a `DOMTree`.
///
/// Like the tests, each case is run in three documents: an HTML document in
/// no-quirks mode, one in quirks mode, and an XML document.
struct WPTAttributeCaseTests {
  static let folder = "css/selectors/attribute-selectors/attribute-case"

  /// The documents the tests run every case in.
  enum Mode: String, CaseIterable {
    case standards = "standards mode"
    case quirks = "quirks mode"
    case xml = "XML"

    var language: DocumentLanguage { self == .xml ? .xml : .html }
    var documentMode: DocumentMode { self == .quirks ? .quirks : .noQuirks }
  }

  /// `semantics.html`: selectors with the attributes of a `div` they match
  /// (`match`, and `matchHTMLOnly` outside XML) or do not match (`nomatch`).
  @Test
  func semantics() throws {
    let path = "\(Self.folder)/semantics.html"
    let script = try Self.script(at: path)
    var cases: [String] = []
    var failures: Set<String> = []
    for mode in Mode.allCases {
      var lists = [("match", true), ("nomatch", false)]
      if mode != .xml {
        lists.append(("matchHTMLOnly", true))
      }
      for (list, expected) in lists {
        let entries = try #require(ScriptValue.array(assignedTo: list, in: script)).elements
        for (index, entry) in entries.enumerated() {
          let name = "\(list) \(index) in \(mode.rawValue)"
          cases.append(name)
          if Self.matches(entry, in: mode) != expected {
            failures.insert(name)
          }
        }
      }
    }
    try ConformanceRatchet.check(path: path, cases: cases, failures: failures)
  }

  /// `syntax.html`: selectors that are valid, and then match a `div` with
  /// `foo="BAR"` and `baz="quux"`, and selectors that are invalid.
  @Test
  func syntax() throws {
    let path = "\(Self.folder)/syntax.html"
    let script = try Self.script(at: path)
    let attributes = ScriptValue.array([
      .array([.string(""), .string("foo"), .string("BAR")]),
      .array([.string(""), .string("baz"), .string("quux")]),
    ])
    var cases: [String] = []
    var failures: Set<String> = []
    for mode in Mode.allCases {
      for (list, expected) in [("valid", true), ("invalid", nil as Bool?)] {
        let entries = try #require(ScriptValue.array(assignedTo: list, in: script)).elements
        for (index, selector) in entries.enumerated() {
          let name = "\(list) \(index) in \(mode.rawValue)"
          cases.append(name)
          let entry = ScriptValue.array([selector] + attributes.elements)
          if Self.matches(entry, in: mode) != expected {
            failures.insert(name)
          }
        }
      }
    }
    try ConformanceRatchet.check(path: path, cases: cases, failures: failures)
  }

  /// `cssom.html`: selectors with what `selectorText` serializes them to.
  @Test
  func cssom() throws {
    let path = "\(Self.folder)/cssom.html"
    let script = try Self.script(at: path)
    let entries = try #require(ScriptValue.array(assignedTo: "tests", in: script)).elements
    var cases: [String] = []
    var failures: Set<String> = []
    for (index, entry) in entries.enumerated() {
      let name = "tests \(index)"
      cases.append(name)
      let input = entry.elements.first?.text ?? ""
      let expected = entry.elements.last?.text
      if SelectorParser().parseSelectorList(input)?.serialization != expected {
        failures.insert(name)
      }
    }
    try ConformanceRatchet.check(path: path, cases: cases, failures: failures)
  }

  private static func script(at path: String) throws -> String {
    try String(contentsOf: ConformanceRatchet.suite.appending(path: path), encoding: .utf8)
  }

  /// Does what the tests do with one case: a `div` in a document of `mode`
  /// gets the entry's attributes, each `[namespace, name, value]`, and the
  /// entry's selector, which may start with one `@namespace` rule, is
  /// matched against it.
  ///
  /// - Returns: Whether the selector matches, or `nil` when it is invalid.
  private static func matches(_ entry: ScriptValue, in mode: Mode) -> Bool? {
    var tree = DOMTree()
    let document = tree.createDocument(language: mode.language)
    tree.setMode(mode.documentMode, of: document)
    let div = tree.createElement(localName: "div", namespace: .htmlNamespace, in: document)
    _ = try? tree.append(div, to: document)
    for attribute in entry.elements.dropFirst() {
      let parts = attribute.elements.compactMap(\.text)
      let namespace = parts[0].isEmpty ? nil : parts[0]
      let attribute = Attribute(localName: parts[1], value: parts[2], namespace: namespace)
      tree.setAttribute(attribute, on: div)
    }

    var selector = entry.elements.first?.text ?? ""
    var namespaces = SelectorNamespaces()
    if selector.hasPrefix("@namespace ") {
      // `@namespace x 'uri'; selector`
      let pieces = selector.split(separator: "'", maxSplits: 2, omittingEmptySubsequences: false)
      let prefix = pieces[0].dropFirst("@namespace ".count).trimmingCharacters(in: .whitespaces)
      namespaces.prefixes[prefix] = String(pieces[1])
      selector = String(pieces[2].dropFirst())
    }
    guard let list = SelectorParser(namespaces: namespaces).parseSelectorList(selector) else {
      return nil
    }
    return SelectorMatcher(tree: DOMSelectorTree(tree: tree)).matches(list, div)
  }
}
