import DOM
import DocumentParser
import Foundation
import Infra

/// One test from an html5lib tree-construction `.dat` file. The format is described in
/// `Suites/wpt/html/syntax/parsing/resources/README.md`.
struct HTML5LibTreeConstructionCase {
  var data = ""

  /// The `#document-fragment` line: the context element, as in `svg path` or `td`.
  var fragmentContext: String?

  /// `true` for `#script-on`, `false` for `#script-off`, `nil` for a test that runs both ways.
  var isScriptingEnabled: Bool?

  var expectedDocument = ""

  /// The scripting flag values the test runs with.
  var scriptingModes: [Bool] {
    isScriptingEnabled.map { [$0] } ?? [false, true]
  }

  /// The first line of the input, made safe to keep in an expected-failures list.
  var summary: String {
    let firstLine = data.prefix { $0 != "\n" }.prefix(60)
    let scalars = firstLine.unicodeScalars.map { $0.isASCII && $0.value >= 0x20 ? $0 : "?" }
    return String(String.UnicodeScalarView(scalars))
  }

  /// Every test in the file at `url`.
  static func load(from url: URL) throws -> [HTML5LibTreeConstructionCase] {
    let text = try String(contentsOf: url, encoding: .utf8)
    var reader = Reader()
    for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
      reader.read(line)
    }
    return reader.finish()
  }

  /// Parses the input into a `DOMTree` with the scripting flag set as given. Returns `nil`
  /// when the tree is exactly the expected one, and otherwise what was built instead.
  func mismatch(isScriptingEnabled: Bool) -> String? {
    let actual = parse(isScriptingEnabled: isScriptingEnabled)
    return actual == expectedDocument ? nil : "built\n\(actual)\nexpected\n\(expectedDocument)"
  }

  /// The tree built from the input, in the suite's format.
  private func parse(isScriptingEnabled: Bool) -> String {
    var tree = DocumentTree()
    guard let fragmentContext else {
      let document = tree.parseDocument(data, isScriptingEnabled: isScriptingEnabled)
      return tree.html5libFormat(of: document)
    }
    // The context element is an element of an otherwise empty HTML document in no-quirks
    // mode, as the suite's README describes.
    let document = tree.dom.createDocument(language: .html)
    let (namespace, localName) = Self.context(named: fragmentContext)
    let context = tree.dom.createElement(localName: localName, namespace: namespace, in: document)
    tree.parseFragment(data, into: context, isScriptingEnabled: isScriptingEnabled)
    let target = tree.templateContents(of: context) ?? context
    return tree.html5libFormat(of: target)
  }

  /// The context element a `#document-fragment` line names: `td`, `svg path`, `math mi`.
  private static func context(named name: String) -> (namespace: String, localName: String) {
    if name.hasPrefix("svg ") {
      return (String.svgNamespace, String(name.dropFirst(4)))
    }
    if name.hasPrefix("math ") {
      return (String.mathMLNamespace, String(name.dropFirst(5)))
    }
    return (String.htmlNamespace, name)
  }
}

extension HTML5LibTreeConstructionCase {
  private enum Section {
    case data
    case description
    case document
    case documentFragment
    case errors
  }

  /// Reads a `.dat` file one line at a time.
  private struct Reader {
    var cases: [HTML5LibTreeConstructionCase] = []
    var current: HTML5LibTreeConstructionCase?
    var section = Section.document
    var lines: [Substring] = []
    var previousLine: Substring = ""

    /// Whether a `#script-on`, `#script-off`, or `#document` line is a directive here, and
    /// not part of the input or of the expected tree.
    var isBetweenDataAndDocument: Bool { section == .errors || section == .documentFragment }

    mutating func read(_ line: Substring) {
      defer { previousLine = line }
      // A test starts after a blank line, or at the top of the file.
      let startsCase = section == .document && previousLine.isEmpty
      switch line {
      case "#data" where startsCase, "#description" where startsCase:
        finishCase()
        current = HTML5LibTreeConstructionCase()
        section = line == "#data" ? .data : .description
      case "#data" where section == .description:
        finishSection()
        section = .data
      case "#document" where isBetweenDataAndDocument:
        finishSection()
        section = .document
      case "#document-fragment" where section == .errors:
        finishSection()
        section = .documentFragment
      case "#errors" where section == .data:
        finishSection()
        section = .errors
      case "#new-errors" where section == .errors:
        break
      case "#script-off" where isBetweenDataAndDocument:
        current?.isScriptingEnabled = false
      case "#script-on" where isBetweenDataAndDocument:
        current?.isScriptingEnabled = true
      default:
        lines.append(line)
      }
    }

    mutating func finish() -> [HTML5LibTreeConstructionCase] {
      finishCase()
      return cases
    }

    private mutating func finishCase() {
      finishSection()
      if let current { cases.append(current) }
      current = nil
    }

    private mutating func finishSection() {
      let content = lines.joined(separator: "\n")
      lines = []
      switch section {
      case .data: current?.data = content
      case .description, .errors: break
      case .document: current?.expectedDocument = Self.trimmingTrailingNewlines(content)
      case .documentFragment: current?.fragmentContext = content
      }
    }

    private static func trimmingTrailingNewlines(_ text: String) -> String {
      var text = Substring(text)
      while text.hasSuffix("\n") {
        text = text.dropLast()
      }
      return String(text)
    }
  }
}
