import DOM
import HTMLParser
import Infra

/// Converts between the parser's namespace enums and the DOM's namespace strings.
enum NamespaceMapping {
  static func uri(of namespace: HTMLNamespace) -> String {
    switch namespace {
    case .html: .htmlNamespace
    case .mathML: .mathMLNamespace
    case .svg: .svgNamespace
    }
  }

  static func uri(of namespace: HTMLAttributeNamespace) -> String {
    switch namespace {
    case .xlink: .xlinkNamespace
    case .xml: .xmlNamespace
    case .xmlns: .xmlnsNamespace
    }
  }

  /// The parser's namespace for an element namespace, or nil for one the parser never
  /// creates elements in.
  static func elementNamespace(_ uri: String?) -> HTMLNamespace? {
    switch uri {
    case String.htmlNamespace: .html
    case String.mathMLNamespace: .mathML
    case String.svgNamespace: .svg
    default: nil
    }
  }

  static func attributeNamespace(_ uri: String?) -> HTMLAttributeNamespace? {
    switch uri {
    case String.xlinkNamespace: .xlink
    case String.xmlNamespace: .xml
    case String.xmlnsNamespace: .xmlns
    default: nil
    }
  }

  static func attribute(_ attribute: HTMLTreeAttribute) -> Attribute {
    Attribute(
      localName: attribute.localName,
      value: attribute.value,
      namespace: attribute.namespace.map(uri(of:)),
      prefix: attribute.prefix
    )
  }

  static func treeAttribute(_ attribute: Attribute) -> HTMLTreeAttribute {
    HTMLTreeAttribute(
      namespace: attributeNamespace(attribute.namespace),
      prefix: attribute.prefix,
      localName: attribute.localName,
      value: attribute.value
    )
  }

  static func documentMode(_ mode: HTMLDocumentMode) -> DocumentMode {
    switch mode {
    case .limitedQuirks: .limitedQuirks
    case .noQuirks: .noQuirks
    case .quirks: .quirks
    }
  }

  static func documentMode(_ mode: DocumentMode) -> HTMLDocumentMode {
    switch mode {
    case .limitedQuirks: .limitedQuirks
    case .noQuirks: .noQuirks
    case .quirks: .quirks
    }
  }
}
