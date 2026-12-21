import DOM
import Foundation
import Infra
import Selectors

/// A `DOMTree` built from an XML fixture file, so that the trees selectors
/// are matched against are real markup read by a real parser.
///
/// The markup is XML, namespaces and all; an HTML document is written as
/// XHTML and built as an HTML document, which is what the HTML parser would
/// have produced for the same elements.
///
/// Two attributes are the fixture's own and do not reach the tree:
/// `test-states`, the space-separated names of the states the element is
/// in (`hover focus`), for the pseudo-classes only a host can answer; and
/// `test-custom-states`, the custom states of a custom element, for
/// `:state()`.
struct XMLFixtureDocument {
  var tree = DOMTree()
  private(set) var document: NodeID
  var states: [NodeID: Set<ElementState>] = [:]
  var customStates: [NodeID: Set<String>] = [:]

  /// Every element of the document, in tree order.
  var elements: [NodeID] {
    tree.descendants(of: document).filter { tree.kind(of: $0) == .element }
  }

  /// The element with this ID.
  func element(withID id: String) -> NodeID? {
    tree.element(withID: id, in: document)
  }

  /// Reads the XML file at `url` into a new document.
  ///
  /// - Parameters:
  ///   - language: Whether the document is an HTML document or an XML one.
  ///   - mode: The document's quirks mode.
  init(contentsOf url: URL, language: DocumentLanguage, mode: DocumentMode) throws {
    document = tree.createDocument(language: language)
    tree.setMode(mode, of: document)

    let builder = Builder(fixture: self)
    guard let parser = XMLParser(contentsOf: url) else { throw CocoaError(.fileNoSuchFile) }
    parser.shouldProcessNamespaces = true
    parser.shouldReportNamespacePrefixes = true
    parser.delegate = builder
    guard parser.parse() else { throw parser.parserError ?? CocoaError(.fileReadCorruptFile) }
    self = builder.fixture
  }

  /// Receives the XML parser's events and appends nodes to the tree.
  private final class Builder: NSObject, XMLParserDelegate {
    var fixture: XMLFixtureDocument
    /// The node new children are appended to.
    var current: NodeID
    /// The namespace each prefix in scope stands for, innermost last.
    var prefixes: [(prefix: String, namespace: String)] = []

    init(fixture: XMLFixtureDocument) {
      self.fixture = fixture
      current = fixture.document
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
      let element = fixture.tree.createElement(
        localName: localName,
        namespace: namespace,
        in: fixture.document
      )
      // Sorted, so that the order of attributes does not depend on a
      // dictionary's.
      for (name, value) in attributes.sorted(by: { $0.key < $1.key }) {
        setAttribute(named: name, to: value, on: element)
      }
      append(element)
      current = element
    }

    func parser(
      _: XMLParser,
      didEndElement _: String,
      namespaceURI _: String?,
      qualifiedName _: String?
    ) {
      current = fixture.tree.parent(of: current) ?? fixture.document
    }

    func parser(_: XMLParser, foundCharacters string: String) {
      // The parser may deliver one run of text in pieces.
      if let last = fixture.tree.lastChild(of: current), fixture.tree.kind(of: last) == .text {
        let text = (fixture.tree.data(of: last) ?? "") + string
        fixture.tree.setData(text, of: last)
      } else if fixture.tree.kind(of: current) == .element {
        append(fixture.tree.createTextNode(string, in: fixture.document))
      }
    }

    func parser(_: XMLParser, foundComment comment: String) {
      append(fixture.tree.createComment(comment, in: fixture.document))
    }

    private func append(_ node: NodeID) {
      // A well-formed document never asks for an insertion the DOM refuses.
      _ = try? fixture.tree.append(node, to: current)
    }

    private func setAttribute(named qualifiedName: String, to value: String, on element: NodeID) {
      if qualifiedName == "test-states" {
        let names = value.split(separator: " ").map(String.init)
        fixture.states[element] = Set(names.compactMap(ElementState.init(rawValue:)))
        return
      }
      if qualifiedName == "test-custom-states" {
        fixture.customStates[element] = Set(value.split(separator: " ").map(String.init))
        return
      }
      guard qualifiedName != "xmlns", !qualifiedName.hasPrefix("xmlns:") else { return }
      let parts = qualifiedName.split(separator: ":", maxSplits: 1).map(String.init)
      var attribute = Attribute(localName: qualifiedName, value: value)
      if parts.count == 2 {
        attribute.prefix = parts[0]
        attribute.localName = parts[1]
        attribute.namespace = parts[0] == "xml" ? .xmlNamespace : namespace(ofPrefix: parts[0])
      }
      fixture.tree.setAttribute(attribute, on: element)
    }

    private func namespace(ofPrefix prefix: String) -> String? {
      prefixes.last { $0.prefix == prefix }?.namespace
    }
  }
}
