import DOM
import DocumentParser
import Foundation
import Infra

/// One subtest of a web-platform-tests page that sets `innerHTML` and reads the result, ported
/// to a fixture in `Tests/Fixtures/WPT/<upstream path>.json`.
///
/// The steps are those of the page: parse `document` as a whole document (a page with no
/// markup of its own still has `html`, `head`, and `body`), then parse each of `fragments` in
/// turn into its context element. `expected` is checked against the node whose children the
/// last fragment replaced (the template contents for a `template`), or the document when there
/// is no fragment.
struct WPTFragmentCase: Decodable {
  /// A fixture file: the subtests of one upstream page, in its order.
  struct File: Decodable {
    var tests: [WPTFragmentCase]

    static func load(from url: URL) throws -> [WPTFragmentCase] {
      try JSONDecoder().decode(File.self, from: Data(contentsOf: url)).tests
    }
  }

  /// A context element: a new element `create` made by the document and not inserted
  /// (`document.createElement`), or the element whose ID is `id`, looked for first in what the
  /// previous fragment produced and then in the document.
  struct Context: Decodable {
    var create: String?
    var id: String?
  }

  struct Fragment: Decodable {
    var context: Context
    var markup: String
  }

  /// What the page asserts. `counts` is the number of descendant elements with each tag name;
  /// `serialization` is the context element's `innerHTML`; `inputFormOwner` is `form` when the
  /// first `input` belongs to the first `form`, or `none` when it belongs to no form.
  struct Expected: Decodable {
    var counts: [String: Int]?
    var serialization: String?
    var inputFormOwner: String?
  }

  var name: String
  var document: String?
  var isScriptingEnabled: Bool?
  var fragments: [Fragment]?
  var expected: Expected

  /// What differs from `expected`, or `nil` when the subtest passes.
  func mismatch() -> String? {
    var tree = DocumentTree()
    let scripting = isScriptingEnabled ?? false
    let document = tree.parseDocument(self.document ?? "", isScriptingEnabled: scripting)
    var context: NodeID?
    var root = document
    for fragment in fragments ?? [] {
      guard let element = element(for: fragment.context, tree: &tree, near: root, in: document)
      else { return "no context element \(fragment.context)" }
      tree.parseFragment(fragment.markup, into: element, isScriptingEnabled: scripting)
      context = element
      root = tree.templateContents(of: element) ?? element
    }
    return mismatches(in: tree, root: root, context: context).first
  }

  private func element(
    for context: Context,
    tree: inout DocumentTree,
    near root: NodeID,
    in document: NodeID
  ) -> NodeID? {
    if let localName = context.create {
      return tree.dom.createElement(localName: localName, namespace: .htmlNamespace, in: document)
    }
    guard let id = context.id else { return nil }
    return tree.dom.element(withID: id, in: root) ?? tree.dom.element(withID: id, in: document)
  }

  private func mismatches(in tree: DocumentTree, root: NodeID, context: NodeID?) -> [String] {
    var found: [String] = []
    for (name, count) in (expected.counts ?? [:]).sorted(by: { $0.key < $1.key }) {
      let actual = tree.dom.elements(withTagName: name, in: root).count
      if actual != count { found.append("\(actual) \(name) elements, expected \(count)") }
    }
    if let serialization = expected.serialization, let context {
      let actual = tree.serializeHTMLFragment(
        of: context, isScriptingEnabled: isScriptingEnabled ?? false)
      if actual != serialization { found.append("innerHTML \(actual), expected \(serialization)") }
    }
    if let owner = expected.inputFormOwner {
      let actual = inputFormOwner(in: tree, root: root)
      if actual != owner { found.append("input form owner \(actual), expected \(owner)") }
    }
    return found
  }

  private func inputFormOwner(in tree: DocumentTree, root: NodeID) -> String {
    guard let input = tree.dom.elements(withTagName: "input", in: root).first else {
      return "no input"
    }
    let form = tree.dom.elements(withTagName: "form", in: root).first
    switch tree.formOwner(of: input) {
    case nil: return "none"
    case form: return "form"
    default: return "another form"
    }
  }
}
