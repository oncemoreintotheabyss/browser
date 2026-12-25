/// The `Sanitizer` methods that change which attributes a configuration keeps, each returning
/// whether it changed the configuration, which stays valid.
extension SanitizerConfig {
  /// `allowAttribute(attribute)`.
  ///
  /// https://html.spec.whatwg.org/#dom-sanitizer-allowattribute
  public mutating func allowAttribute(_ input: SanitizerNameInput) -> Bool {
    let name = SanitizerName(canonicalizing: input)
    guard let allowed = attributes else { return removeAttributes.removeAll(name) }
    if dataAttributes == true, name.isCustomDataAttribute { return false }
    if allowed.contains(name) { return false }
    _ = removeFromElements(name, removingFromRemoveLists: false)
    attributes = allowed + [name]
    return true
  }

  /// `removeAttribute(attribute)`: "remove an attribute".
  ///
  /// https://html.spec.whatwg.org/#remove-an-attribute-from-sanitizer-config
  public mutating func removeAttribute(_ input: SanitizerNameInput) -> Bool {
    let name = SanitizerName(canonicalizing: input)
    if attributes != nil {
      let modified = attributes.removeAll(name)
      let removedLocally = removeFromElements(name, removingFromRemoveLists: true)
      return modified || removedLocally
    }
    if removeAttributes?.contains(name) == true { return false }
    _ = removeFromElements(name, removingFromRemoveLists: true)
    removeAttributes = (removeAttributes ?? []) + [name]
    return true
  }

  /// `setDataAttributes(allow)`.
  ///
  /// https://html.spec.whatwg.org/#dom-sanitizer-setdataattributes
  public mutating func setDataAttributes(_ allow: Bool) -> Bool {
    guard attributes != nil, dataAttributes != allow else { return false }
    if allow {
      elements = elements?.map { element in
        var element = element
        element.attributes?.removeAll(where: \.isCustomDataAttribute)
        return element
      }
      attributes?.removeAll(where: \.isCustomDataAttribute)
    }
    dataAttributes = allow
    return true
  }

  /// Takes `name` out of every element's own `attributes` list, and out of their
  /// `removeAttributes` lists too when asked: whether an `attributes` list held it.
  private mutating func removeFromElements(
    _ name: SanitizerName, removingFromRemoveLists: Bool
  ) -> Bool {
    var removed = false
    elements = elements?.map { element in
      var element = element
      if element.attributes.removeAll(name) { removed = true }
      if removingFromRemoveLists { _ = element.removeAttributes.removeAll(name) }
      return element
    }
    return removed
  }
}
