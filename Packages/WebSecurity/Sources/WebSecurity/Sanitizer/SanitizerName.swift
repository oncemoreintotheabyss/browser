import Infra

/// An element's or an attribute's name in a canonical Sanitizer configuration: a local name
/// and a namespace, as the canonical `SanitizerElementNamespace` and
/// `SanitizerAttributeNamespace` dictionaries hold them.
///
/// https://html.spec.whatwg.org/#canonicalize-a-sanitizer-name
public struct SanitizerName: Sendable, Hashable {
  public var name: String
  public var namespace: String?

  public init(name: String, namespace: String?) {
    self.name = name
    self.namespace = namespace
  }

  /// "Canonicalize a sanitizer name": a string is a name in `defaultNamespace`; a
  /// dictionary's empty namespace is null.
  ///
  /// https://html.spec.whatwg.org/#canonicalize-a-sanitizer-name
  public init(canonicalizing input: SanitizerNameInput, defaultNamespace: String? = nil) {
    switch input {
    case .string(let name):
      self.init(name: name, namespace: defaultNamespace)
    case .dictionary(let name, let namespace):
      self.init(name: name, namespace: namespace == "" ? nil : namespace)
    }
  }

  /// "Canonicalize a sanitizer element": a name in the HTML namespace unless it says otherwise.
  ///
  /// https://html.spec.whatwg.org/#canonicalize-a-sanitizer-element
  public init(canonicalizingElement input: SanitizerNameInput) {
    self.init(canonicalizing: input, defaultNamespace: .htmlNamespace)
  }

  /// Whether this is a custom data attribute's name: `data-` and more, in no namespace.
  ///
  /// The HTML Standard also asks for an XML-compatible name with no ASCII upper alpha; like
  /// the attribute check, which asks only for the prefix, this asks only for the prefix.
  ///
  /// https://html.spec.whatwg.org/#custom-data-attribute
  var isCustomDataAttribute: Bool {
    namespace == nil && "data-".isCodeUnitPrefix(of: name)
  }

  /// "Compare sanitizer items": null namespaces first, then by namespace, then by name, each
  /// by code units.
  ///
  /// https://html.spec.whatwg.org/#compare-sanitizer-items
  static func sortsBefore(_ left: SanitizerName, _ right: SanitizerName) -> Bool {
    switch (left.namespace, right.namespace) {
    case (nil, .some): return true
    case (.some, nil): return false
    case (.some(let leftNamespace), .some(let rightNamespace)) where leftNamespace != rightNamespace:
      return leftNamespace.isCodeUnitLessThan(rightNamespace)
    default: return left.name.isCodeUnitLessThan(right.name)
    }
  }
}

/// A `SanitizerElement` or `SanitizerAttribute` as a script gives it, after Web IDL has
/// converted it: a string, or a dictionary whose `namespace` member is there, its IDL default
/// filled in.
public enum SanitizerNameInput: Sendable, Hashable {
  case string(String)
  case dictionary(name: String, namespace: String?)
}
