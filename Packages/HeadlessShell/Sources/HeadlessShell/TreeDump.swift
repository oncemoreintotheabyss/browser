import DOM
import DocumentParser

/// Parses markup as the options say and writes the resulting tree.
struct TreeDump {
  let options: Options

  /// The printed tree, ending with a newline.
  func render(_ html: String) -> String {
    var tree = DocumentTree()
    let root: NodeID
    let heading: String
    if let fragmentContext = options.fragmentContext {
      root = parseFragment(html, context: fragmentContext, into: &tree)
      heading = "#document-fragment (context: \(fragmentContext))"
    } else {
      root = tree.parseDocument(html, isScriptingEnabled: options.isScriptingEnabled)
      heading = "#document (\(Self.modeName(tree.dom.mode(of: root) ?? .noQuirks)))"
    }
    switch options.format {
    case .html5lib:
      let text = tree.html5libFormat(of: root)
      return text.isEmpty ? "" : text + "\n"
    case .outline:
      let lines = [heading] + TreeOutline(tree: tree).lines(under: root, depth: 1)
      return lines.joined(separator: "\n") + "\n"
    }
  }

  /// Parses into a context element made for the purpose in an empty HTML document, and
  /// returns the node whose children are the result.
  private func parseFragment(
    _ html: String,
    context name: String,
    into tree: inout DocumentTree
  ) -> NodeID {
    let document = tree.dom.createDocument(language: .html)
    let (namespace, localName) = Self.contextName(name)
    let context = tree.dom.createElement(localName: localName, namespace: namespace, in: document)
    tree.parseFragment(html, into: context, isScriptingEnabled: options.isScriptingEnabled)
    return tree.templateContents(of: context) ?? context
  }

  /// `td` is an HTML element; `svg path` and `math mi` are in those namespaces.
  static func contextName(_ name: String) -> (namespace: String, localName: String) {
    if name.hasPrefix("svg ") { return (Namespace.svg, String(name.dropFirst(4))) }
    if name.hasPrefix("math ") { return (Namespace.mathML, String(name.dropFirst(5))) }
    return (Namespace.html, name)
  }

  static func modeName(_ mode: DocumentMode) -> String {
    switch mode {
    case .limitedQuirks: "limited-quirks mode"
    case .noQuirks: "no-quirks mode"
    case .quirks: "quirks mode"
    }
  }
}
