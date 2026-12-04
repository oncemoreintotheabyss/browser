/// The namespace of an element the HTML parser creates. The parser never creates an element
/// in any other namespace.
public enum HTMLNamespace: Equatable, Sendable {
  /// `http://www.w3.org/1999/xhtml`
  case html

  /// `http://www.w3.org/1998/Math/MathML`
  case mathML

  /// `http://www.w3.org/2000/svg`
  case svg
}

/// The namespace of an attribute on an element in foreign content. An attribute of an HTML
/// element, and most attributes in foreign content, have no namespace.
public enum HTMLAttributeNamespace: Equatable, Sendable {
  /// `http://www.w3.org/1999/xlink`
  case xlink

  /// `http://www.w3.org/XML/1998/namespace`
  case xml

  /// `http://www.w3.org/2000/xmlns/`
  case xmlns
}
