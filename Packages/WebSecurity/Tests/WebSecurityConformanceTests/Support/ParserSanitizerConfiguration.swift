import HTMLParser
import Infra
import WebSecurity

/// This package's Sanitizer configuration as the HTML parser asks it while it parses for
/// `setHTML()` and `parseHTML()`: the parser's namespaces turned into the namespace URLs the
/// configuration's names carry.
struct ParserSanitizerConfiguration: HTMLSanitizerConfiguration {
  let config: SanitizerConfig

  func action(forElementNamed localName: String, namespace: HTMLNamespace) -> HTMLSanitizerAction {
    switch config.action(forElement: localName, namespace: namespace.url) {
    case .keep: .keep
    case .remove: .remove
    case .replaceWithChildren: .replaceWithChildren
    }
  }

  func allowsAttribute(
    _ attribute: HTMLTreeAttribute, onElementNamed localName: String, namespace: HTMLNamespace
  ) -> Bool {
    config.allowsAttribute(
      localName: attribute.localName, namespace: attribute.namespace?.url,
      value: attribute.value, elementLocalName: localName, elementNamespace: namespace.url)
  }

  var allowsComments: Bool { config.allowsComments }

  func allowsProcessingInstruction(target: String) -> Bool {
    config.allowsProcessingInstruction(target: target)
  }
}

extension HTMLNamespace {
  fileprivate var url: String {
    switch self {
    case .html: .htmlNamespace
    case .mathML: .mathMLNamespace
    case .svg: .svgNamespace
    }
  }
}

extension HTMLAttributeNamespace {
  fileprivate var url: String {
    switch self {
    case .xlink: .xlinkNamespace
    case .xml: .xmlNamespace
    case .xmlns: .xmlnsNamespace
    }
  }
}
