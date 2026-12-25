/// An element in a canonical configuration's `elements` list: its name, and the attributes
/// allowed or removed on it alone, each list there or not, as a
/// `SanitizerElementNamespaceWithAttributes` dictionary has them.
///
/// https://html.spec.whatwg.org/#canonicalize-a-sanitizer-element-with-attributes
public struct SanitizerElement: Sendable, Hashable {
  public var name: SanitizerName
  public var attributes: [SanitizerName]?
  public var removeAttributes: [SanitizerName]?

  public init(
    name: SanitizerName, attributes: [SanitizerName]? = nil,
    removeAttributes: [SanitizerName]? = nil
  ) {
    self.name = name
    self.attributes = attributes
    self.removeAttributes = removeAttributes
  }

  /// "Canonicalize a sanitizer element with attributes": its name, its lists canonicalized,
  /// and an empty `removeAttributes` when it has neither list.
  ///
  /// https://html.spec.whatwg.org/#canonicalize-a-sanitizer-element-with-attributes
  public init(canonicalizing input: SanitizerElementInput) {
    self.init(name: SanitizerName(canonicalizingElement: input.name))
    attributes = input.attributes.map { $0.map { SanitizerName(canonicalizing: $0) } }
    removeAttributes = input.removeAttributes.map { $0.map { SanitizerName(canonicalizing: $0) } }
    if attributes == nil, removeAttributes == nil { removeAttributes = [] }
  }
}

/// A `SanitizerElementWithAttributes` as a script gives it: a string, or a dictionary whose
/// `attributes` and `removeAttributes` members may be missing. A string has neither.
public struct SanitizerElementInput: Sendable, Hashable {
  public var name: SanitizerNameInput
  public var attributes: [SanitizerNameInput]?
  public var removeAttributes: [SanitizerNameInput]?

  public init(
    name: SanitizerNameInput, attributes: [SanitizerNameInput]? = nil,
    removeAttributes: [SanitizerNameInput]? = nil
  ) {
    self.name = name
    self.attributes = attributes
    self.removeAttributes = removeAttributes
  }

  /// The element as a configuration holds it, as a script would write it back.
  public init(_ element: SanitizerElement) {
    self.init(
      name: .dictionary(name: element.name.name, namespace: element.name.namespace),
      attributes: element.attributes.map { $0.map(SanitizerNameInput.init) },
      removeAttributes: element.removeAttributes.map { $0.map(SanitizerNameInput.init) })
  }
}

extension SanitizerNameInput {
  /// The canonical name as a dictionary, as `get()` gives it to a script.
  public init(_ name: SanitizerName) {
    self = .dictionary(name: name.name, namespace: name.namespace)
  }
}
