import DOM
import DocumentLoader
import DocumentParser
import Infra
import TextEncoding

/// Parses a response as the options say and writes the resulting tree.
struct TreeDump {
  let options: Options

  /// The printed tree, ending with a newline. `isLocal` says the bytes came from this machine,
  /// which lets the loader detect UTF-8.
  func render(_ response: TransportResponse, isLocal: Bool) throws(LoadingError) -> String {
    let loader = DocumentLoader(isScriptingEnabled: options.isScriptingEnabled)
    var tree: DocumentTree
    let root: NodeID
    let heading: String
    let encoding: SniffedEncoding
    if let fragmentContext = options.fragmentContext {
      let decoded = try loader.decode(response, isLocal: isLocal)
      tree = DocumentTree()
      root = parseFragment(decoded.text, context: fragmentContext, into: &tree)
      heading = "#document-fragment (context: \(fragmentContext))"
      encoding = decoded.encoding
    } else {
      let loaded = try loader.document(from: response, isLocal: isLocal)
      tree = loaded.tree
      root = loaded.document
      heading = "#document (\(Self.modeName(tree.dom.mode(of: root) ?? .noQuirks)))"
      encoding = SniffedEncoding(encoding: loaded.encoding, confidence: loaded.confidence)
    }
    switch options.format {
    case .html5lib:
      let text = tree.html5libFormat(of: root)
      return text.isEmpty ? "" : text + "\n"
    case .outline:
      let lines =
        [Self.encodingLine(encoding), heading]
        + TreeOutline(tree: tree).lines(under: root, depth: 1)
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

  /// `#encoding windows-1252 (tentative)`: the encoding's name in the standard and the
  /// confidence.
  static func encodingLine(_ sniffed: SniffedEncoding) -> String {
    let confidence = sniffed.confidence == .certain ? "certain" : "tentative"
    return "#encoding \(sniffed.encoding.name) (\(confidence))"
  }

  /// `td` is an HTML element; `svg path` and `math mi` are in those namespaces.
  static func contextName(_ name: String) -> (namespace: String, localName: String) {
    if name.hasPrefix("svg ") { return (.svgNamespace, String(name.dropFirst(4))) }
    if name.hasPrefix("math ") { return (.mathMLNamespace, String(name.dropFirst(5))) }
    return (.htmlNamespace, name)
  }

  static func modeName(_ mode: DocumentMode) -> String {
    switch mode {
    case .limitedQuirks: "limited-quirks mode"
    case .noQuirks: "no-quirks mode"
    case .quirks: "quirks mode"
    }
  }
}
