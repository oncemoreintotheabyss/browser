import Infra
import WebURL

/// What a sanitizer action is: what the parser does with an element.
///
/// https://html.spec.whatwg.org/#sanitizer-action
public enum SanitizerAction: Sendable, Hashable {
  case keep
  case remove
  case replaceWithChildren
}

/// The questions the HTML parser asks its parser sanitizer configuration as it builds the
/// tree.
extension SanitizerConfig {
  /// "Get the sanitizer action for an element name".
  ///
  /// https://html.spec.whatwg.org/#get-the-sanitizer-action-for-an-element-name
  public func action(forElement localName: String, namespace: String?) -> SanitizerAction {
    let name = SanitizerName(name: localName, namespace: namespace)
    if replaceWithChildrenElements?.contains(name) == true { return .replaceWithChildren }
    if let elements {
      return elements.contains { $0.name == name } ? .keep : .remove
    }
    return removeElements?.contains(name) == true ? .remove : .keep
  }

  /// Whether the configuration "allows comments".
  ///
  /// https://html.spec.whatwg.org/#sanitizer-config-allows-comments
  public var allowsComments: Bool { comments }

  /// Whether the configuration "allows processing instruction target".
  ///
  /// https://html.spec.whatwg.org/#sanitizer-config-allows-processing-instruction-target
  public func allowsProcessingInstruction(target: String) -> Bool {
    if let processingInstructions { return processingInstructions.contains(target) }
    return removeProcessingInstructions?.contains(target) != true
  }

  /// Whether the configuration "allows an attribute" with this name and value on an element
  /// with this name.
  ///
  /// https://html.spec.whatwg.org/#sanitizer-config-allows-an-attribute
  public func allowsAttribute(
    localName: String, namespace: String?, value: String, elementLocalName: String,
    elementNamespace: String?
  ) -> Bool {
    let attribute = SanitizerName(name: localName, namespace: namespace)
    let element = SanitizerName(name: elementLocalName, namespace: elementNamespace)
    guard isListed(attribute, on: element) else { return false }
    if javascriptURLs { return true }
    let pair = SanitizerAttributePair(element: element, attribute: attribute)
    if SanitizerConstants.navigatingURLAttributes.contains(pair), Self.isJavaScriptURL(value) {
      return false
    }
    if elementNamespace == .mathMLNamespace, localName == "href",
      namespace == nil || namespace == .xlinkNamespace, Self.isJavaScriptURL(value)
    {
      return false
    }
    if SanitizerConstants.animatingURLAttributes.contains(pair),
      value == "href" || value == "xlink:href"
    {
      return false
    }
    return true
  }

  /// The list steps of "allows an attribute": whether the element's own lists and the global
  /// ones let the attribute stay, before its value is looked at.
  private func isListed(_ attribute: SanitizerName, on element: SanitizerName) -> Bool {
    let local = elements?.first { $0.name == element }
    if local?.removeAttributes?.contains(attribute) == true { return false }
    if let attributes {
      return attributes.contains(attribute) || local?.attributes?.contains(attribute) == true
        || (attribute.isCustomDataAttribute && dataAttributes == true)
    }
    if let allowed = local?.attributes { return allowed.contains(attribute) }
    return removeAttributes?.contains(attribute) != true
  }

  /// Whether `value` "contains a `javascript:` URL": it parses as a URL whose scheme is
  /// `javascript`.
  ///
  /// https://html.spec.whatwg.org/#contains-a-javascript:-url
  static func isJavaScriptURL(_ value: String) -> Bool {
    WebURL(value)?.scheme == "javascript"
  }
}
