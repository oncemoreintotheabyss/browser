/// The namespace declarations in scope at each open element, and the checks Namespaces in XML
/// 1.0 (Third Edition) makes on names (https://www.w3.org/TR/xml-names/).
struct XMLNamespaceScopes {
  static let xmlNamespace = "http://www.w3.org/XML/1998/namespace"
  static let xmlnsNamespace = "http://www.w3.org/2000/xmlns/"

  /// The prefixes each open element declares, innermost last; the default namespace is the
  /// empty prefix, bound to `nil` when undeclared.
  private var scopes: [[String: String?]] = [["xml": xmlNamespace]]

  /// Opens a scope for the tag's declarations, and resolves its names in it.
  mutating func open(
    _ tag: XMLStartTag, at position: XMLSourcePosition
  ) throws(XMLSyntaxError) -> XMLStartTag {
    let names = try Self.qualifiedNames(of: tag, at: position)
    scopes.append(try Self.declarations(of: tag, names: names, at: position))
    var resolved = tag
    resolved.namespace = try namespace(of: names[0], isElement: true, at: position)
    // Expanded names, a namespace and a local name: no two attributes may share one.
    var expandedNames: Set<[String?]> = []
    for index in tag.attributes.indices {
      let namespace = try namespace(of: names[index + 1], isElement: false, at: position)
      resolved.attributes[index].namespace = namespace
      guard expandedNames.insert([namespace, names[index + 1].localName]).inserted else {
        throw XMLSyntaxError(code: .duplicateAttribute, position: position)
      }
    }
    return resolved
  }

  /// Closes the innermost element's scope.
  mutating func close() {
    scopes.removeLast()
  }

  /// The element's name, then each attribute's, split; each must be a `QName`, and an
  /// element's prefix may not be `xmlns`.
  private static func qualifiedNames(
    of tag: XMLStartTag, at position: XMLSourcePosition
  ) throws(XMLSyntaxError) -> [XMLQualifiedName] {
    var names: [XMLQualifiedName] = []
    for name in [tag.name] + tag.attributes.map(\.name) {
      guard let qualifiedName = XMLQualifiedName(name) else {
        throw XMLSyntaxError(code: .invalidQualifiedName, position: position)
      }
      names.append(qualifiedName)
    }
    if names[0].prefix == "xmlns" {
      throw XMLSyntaxError(code: .invalidNamespaceDeclaration, position: position)
    }
    return names
  }

  /// The namespace declarations among the tag's attributes, checked.
  private static func declarations(
    of tag: XMLStartTag, names: [XMLQualifiedName], at position: XMLSourcePosition
  ) throws(XMLSyntaxError) -> [String: String?] {
    var declarations: [String: String?] = [:]
    for (attribute, name) in zip(tag.attributes, names.dropFirst()) {
      let prefix: String
      if name.prefix == nil, name.localName == "xmlns" {
        prefix = ""
      } else if name.prefix == "xmlns" {
        prefix = name.localName
      } else {
        continue
      }
      guard isAllowed(prefix: prefix, boundTo: attribute.value) else {
        throw XMLSyntaxError(code: .invalidNamespaceDeclaration, position: position)
      }
      declarations[prefix] = attribute.value.isEmpty ? String?.none : attribute.value
    }
    return declarations
  }

  /// Whether a declaration may bind `prefix` (empty for the default namespace) to `value`:
  /// `xml` only to its namespace and nothing else to it, `xmlns` and its namespace never, and
  /// a prefix never to the empty string, which only XML 1.1 allows.
  private static func isAllowed(prefix: String, boundTo value: String) -> Bool {
    if prefix == "xmlns" || value == xmlnsNamespace { return false }
    if prefix == "xml" || value == xmlNamespace { return prefix == "xml" && value == xmlNamespace }
    return prefix.isEmpty || !value.isEmpty
  }

  /// The namespace a name is in: its prefix's, or for an unprefixed element the default
  /// namespace. An unprefixed attribute is in none, and a declaration is in the XMLNS one.
  private func namespace(
    of name: XMLQualifiedName, isElement: Bool, at position: XMLSourcePosition
  ) throws(XMLSyntaxError) -> String? {
    guard let prefix = name.prefix else {
      if isElement { return lookUp("") ?? nil }
      return name.localName == "xmlns" ? Self.xmlnsNamespace : nil
    }
    if prefix == "xmlns", !isElement { return Self.xmlnsNamespace }
    guard let namespace = lookUp(prefix), let namespace else {
      throw XMLSyntaxError(code: .undeclaredPrefix, position: position)
    }
    return namespace
  }

  /// The innermost binding of `prefix`: `nil` when it is not declared, `.some(nil)` when it
  /// is declared empty.
  private func lookUp(_ prefix: String) -> String?? {
    for scope in scopes.reversed() {
      if let binding = scope[prefix] { return binding }
    }
    return nil
  }
}
