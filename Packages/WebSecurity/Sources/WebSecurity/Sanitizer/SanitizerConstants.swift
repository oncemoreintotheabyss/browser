import Infra

/// The HTML Standard's sanitization constants that are lists of names.
///
/// https://html.spec.whatwg.org/#sanitization-constants
enum SanitizerConstants {
  /// The built-in non-replaceable elements list.
  ///
  /// https://html.spec.whatwg.org/#built-in-non-replaceable-elements-list
  static let nonReplaceableElements: [SanitizerName] = [
    SanitizerName(name: "html", namespace: .htmlNamespace),
    SanitizerName(name: "math", namespace: .mathMLNamespace),
    SanitizerName(name: "svg", namespace: .svgNamespace),
  ]

  /// The built-in safe baseline configuration's `removeElements`: the HTML elements whose
  /// sanitization category is Unsafe, the obsolete `frame`, and SVG's `script` and `use`. Its
  /// `removeAttributes` is empty.
  ///
  /// https://html.spec.whatwg.org/#built-in-safe-baseline-configuration
  static let safeBaselineRemoveElements: [SanitizerName] = [
    SanitizerName(name: "base", namespace: .htmlNamespace),
    SanitizerName(name: "embed", namespace: .htmlNamespace),
    SanitizerName(name: "frame", namespace: .htmlNamespace),
    SanitizerName(name: "iframe", namespace: .htmlNamespace),
    SanitizerName(name: "object", namespace: .htmlNamespace),
    SanitizerName(name: "script", namespace: .htmlNamespace),
    SanitizerName(name: "script", namespace: .svgNamespace),
    SanitizerName(name: "use", namespace: .svgNamespace),
  ]

  /// The built-in navigating URL attributes list: the HTML elements' navigating URL
  /// attributes, and SVG `a`'s `href`, in no namespace and in the XLink namespace.
  ///
  /// https://html.spec.whatwg.org/#built-in-navigating-url-attributes-list
  static let navigatingURLAttributes: Set<SanitizerAttributePair> = [
    SanitizerAttributePair(element: "a", .htmlNamespace, attribute: "href"),
    SanitizerAttributePair(element: "area", .htmlNamespace, attribute: "href"),
    SanitizerAttributePair(element: "button", .htmlNamespace, attribute: "formaction"),
    SanitizerAttributePair(element: "form", .htmlNamespace, attribute: "action"),
    SanitizerAttributePair(element: "input", .htmlNamespace, attribute: "formaction"),
    SanitizerAttributePair(element: "a", .svgNamespace, attribute: "href"),
    SanitizerAttributePair(
      element: "a", .svgNamespace, attribute: "href", namespace: .xlinkNamespace),
  ]

  /// The built-in animating URL attributes list: SVG's animation elements' `attributeName`.
  ///
  /// https://html.spec.whatwg.org/#built-in-animating-url-attributes-list
  static let animatingURLAttributes: Set<SanitizerAttributePair> = [
    SanitizerAttributePair(element: "animate", .svgNamespace, attribute: "attributeName"),
    SanitizerAttributePair(element: "animateTransform", .svgNamespace, attribute: "attributeName"),
    SanitizerAttributePair(element: "set", .svgNamespace, attribute: "attributeName"),
  ]
}

/// An element and one of its attributes, as the built-in URL attribute lists pair them.
struct SanitizerAttributePair: Hashable {
  var element: SanitizerName
  var attribute: SanitizerName

  init(element: String, _ elementNamespace: String, attribute: String, namespace: String? = nil) {
    self.element = SanitizerName(name: element, namespace: elementNamespace)
    self.attribute = SanitizerName(name: attribute, namespace: namespace)
  }

  init(element: SanitizerName, attribute: SanitizerName) {
    self.element = element
    self.attribute = attribute
  }
}
