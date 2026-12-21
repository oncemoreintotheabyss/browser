import DOM
import Foundation
import Infra

/// A `DOMTree` built from an XML file by Foundation's `XMLParser`, as an
/// XML document: what a browser builds for an `.xml` or `.xht` file served
/// as XHTML. Comments, CDATA sections (as text), and processing
/// instructions are kept; the DOCTYPE is not.
///
/// Copied from the `Selectors` package's test fixture reader, without its
/// test-only attributes.
struct XMLDocumentReader {
  var tree = DOMTree()
  private(set) var document: NodeID

  init(contentsOf url: URL) throws {
    document = tree.createDocument(language: .xml)
    let builder = Builder(reader: self)
    guard let parser = XMLParser(contentsOf: url) else { throw CocoaError(.fileNoSuchFile) }
    parser.shouldProcessNamespaces = true
    parser.shouldReportNamespacePrefixes = true
    parser.delegate = builder
    guard parser.parse() else { throw parser.parserError ?? CocoaError(.fileReadCorruptFile) }
    self = builder.reader
  }

  /// Receives the XML parser's events and appends nodes to the tree.
  private final class Builder: NSObject, XMLParserDelegate {
    var reader: XMLDocumentReader
    var current: NodeID
    var prefixes: [(prefix: String, namespace: String)] = []

    init(reader: XMLDocumentReader) {
      self.reader = reader
      current = reader.document
    }

    func parser(_: XMLParser, didStartMappingPrefix prefix: String, toURI namespace: String) {
      prefixes.append((prefix, namespace))
    }

    func parser(_: XMLParser, didEndMappingPrefix prefix: String) {
      if let index = prefixes.lastIndex(where: { $0.prefix == prefix }) {
        prefixes.remove(at: index)
      }
    }

    func parser(
      _: XMLParser,
      didStartElement localName: String,
      namespaceURI: String?,
      qualifiedName: String?,
      attributes: [String: String] = [:]
    ) {
      let namespace = namespaceURI.flatMap { $0.isEmpty ? nil : $0 }
      let element = reader.tree.createElement(
        localName: localName, namespace: namespace, in: reader.document)
      for (name, value) in attributes.sorted(by: { $0.key < $1.key }) {
        setAttribute(named: name, to: value, on: element)
      }
      append(element)
      current = element
    }

    func parser(
      _: XMLParser, didEndElement _: String, namespaceURI _: String?, qualifiedName _: String?
    ) {
      current = reader.tree.parent(of: current) ?? reader.document
    }

    func parser(_: XMLParser, foundCharacters string: String) {
      appendText(string)
    }

    func parser(_: XMLParser, foundCDATA data: Data) {
      appendText(String(decoding: data, as: UTF8.self))
    }

    func parser(_: XMLParser, foundComment comment: String) {
      append(reader.tree.createComment(comment, in: reader.document))
    }

    private func appendText(_ string: String) {
      if let last = reader.tree.lastChild(of: current), reader.tree.kind(of: last) == .text {
        reader.tree.setData((reader.tree.data(of: last) ?? "") + string, of: last)
      } else if reader.tree.kind(of: current) == .element {
        append(reader.tree.createTextNode(string, in: reader.document))
      }
    }

    private func append(_ node: NodeID) {
      _ = try? reader.tree.append(node, to: current)
    }

    private func setAttribute(named qualifiedName: String, to value: String, on element: NodeID) {
      guard qualifiedName != "xmlns", !qualifiedName.hasPrefix("xmlns:") else { return }
      let parts = qualifiedName.split(separator: ":", maxSplits: 1).map(String.init)
      var attribute = Attribute(localName: qualifiedName, value: value)
      if parts.count == 2 {
        attribute.prefix = parts[0]
        attribute.localName = parts[1]
        attribute.namespace =
          parts[0] == "xml"
          ? .xmlNamespace : prefixes.last { $0.prefix == parts[0] }?.namespace
      }
      reader.tree.setAttribute(attribute, on: element)
    }
  }
}
