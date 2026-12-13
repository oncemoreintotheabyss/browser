import DOM
import JSLexer

/// The scripts of a check-layout page, read without running them, to tell whether they leave the
/// page as its markup describes it: whether every script only calls `checkLayout`, directly, from
/// `window.onload`, or once `document.fonts.ready` settles.
///
/// A script passes when the only names it uses are the ones such a call needs. Anything else
/// (reading a size to force layout, setting a style, defining a function a handler calls)
/// fails it, even after the last check, since telling which statements run before a check would
/// mean running them.
struct CheckLayoutScripts {
  /// The script files every check-layout page loads, which change nothing on the page.
  static let harnessFiles: Set<String> = [
    "/resources/check-layout-th.js",
    "/resources/testharness.js",
    "/resources/testharnessreport.js",
  ]

  /// The names a script may use and still only check.
  static let checkingNames: Set<String> = [
    "checkLayout",
    "document",
    "fonts",
    "function",
    "onload",
    "ready",
    "then",
    "window",
  ]

  let dom: DOMTree
  let root: NodeID

  /// Whether every script on the page, and every event handler attribute, only checks.
  var onlyCheck: Bool {
    dom.descendants(of: root).allSatisfy { node in
      guard dom.kind(of: node) == .element else { return true }
      return elementOnlyChecks(node)
    }
  }

  private func elementOnlyChecks(_ element: NodeID) -> Bool {
    let handlers = dom.attributeNames(of: element).filter { $0.hasPrefix("on") }
    for handler in handlers where !Self.onlyChecks(dom.attribute(handler, of: element) ?? "") {
      return false
    }
    guard dom.localName(of: element) == "script" else { return true }
    if let file = dom.attribute("src", of: element) {
      return Self.harnessFiles.contains(file)
    }
    return Self.onlyChecks(dom.textContent(of: element) ?? "")
  }

  /// Whether `source` uses no name but the ones a check needs. Source that does not tokenize
  /// does not.
  static func onlyChecks(_ source: String) -> Bool {
    var lexer = JSLexer(source: source, sourceType: .script)
    while let token = try? lexer.nextToken(goal: .inputElementDiv) {
      switch token.kind {
      case .endOfFile: return true
      case .punctuator, .stringLiteral: continue
      case .identifierName(let name) where checkingNames.contains(name.name): continue
      default: return false
      }
    }
    return false
  }
}
