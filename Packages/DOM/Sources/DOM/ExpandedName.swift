import Infra

/// A namespace, a prefix, and a local name: what a qualified name means once
/// its prefix is bound to a namespace.
struct ExpandedName: Hashable, Sendable {
  enum Context {
    case attribute
    case element
  }

  var namespace: String?
  var prefix: String?
  var localName: String

  /// Validates and extracts `namespace` and `qualifiedName`.
  ///
  /// Throws `invalidCharacter` when the prefix or local name is not valid for
  /// `context`, and `namespace` when the prefix and namespace do not go
  /// together.
  ///
  /// https://dom.spec.whatwg.org/#validate-and-extract
  init(
    validating qualifiedName: String,
    namespace: String?,
    context: Context
  ) throws(DOMError) {
    let namespace = namespace == "" ? nil : namespace
    var prefix: String?
    var localName = qualifiedName
    let scalars = qualifiedName.unicodeScalars
    if let colon = scalars.firstIndex(of: ":") {
      let before = String(scalars[..<colon])
      localName = String(scalars[scalars.index(after: colon)...])
      guard NameValidation.isValidNamespacePrefix(before) else { throw .invalidCharacter }
      prefix = before
    }
    switch context {
    case .attribute:
      guard NameValidation.isValidAttributeLocalName(localName) else { throw .invalidCharacter }
    case .element:
      guard NameValidation.isValidElementLocalName(localName) else { throw .invalidCharacter }
    }
    if prefix != nil, namespace == nil { throw .namespace }
    if prefix == "xml", namespace != .xmlNamespace { throw .namespace }
    let namesXMLNS = qualifiedName == "xmlns" || prefix == "xmlns"
    if namesXMLNS, namespace != .xmlnsNamespace { throw .namespace }
    if namespace == .xmlnsNamespace, !namesXMLNS { throw .namespace }
    self.namespace = namespace
    self.prefix = prefix
    self.localName = localName
  }
}
