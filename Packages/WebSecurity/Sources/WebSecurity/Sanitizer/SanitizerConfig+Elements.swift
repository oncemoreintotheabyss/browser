/// The `Sanitizer` methods that change which elements a configuration keeps, each returning
/// whether it changed the configuration, which stays valid.
extension SanitizerConfig {
  /// `allowElement(element)`.
  ///
  /// https://html.spec.whatwg.org/#dom-sanitizer-allowelement
  public mutating func allowElement(_ input: SanitizerElementInput) -> Bool {
    let element = SanitizerElement(canonicalizing: input)
    guard elements != nil else { return allowElementWithoutAllowList(element) }
    let modified = replaceWithChildrenElements.removeAll(element.name)
    let allowed =
      attributes == nil ? withoutGloballyRemoved(element) : withoutGloballyAllowed(element)
    guard let current = elements?.first(where: { $0.name == allowed.name }) else {
      elements?.append(allowed)
      return true
    }
    if allowed == current { return modified }
    elements?.removeAll { $0.name == allowed.name }
    elements?.append(allowed)
    return true
  }

  /// `allowElement()` when the configuration has `removeElements` instead of `elements`.
  private mutating func allowElementWithoutAllowList(_ element: SanitizerElement) -> Bool {
    if element.attributes != nil || !(element.removeAttributes ?? []).isEmpty { return false }
    let modified = replaceWithChildrenElements.removeAll(element.name)
    guard removeElements?.contains(element.name) == true else { return modified }
    _ = removeElements.removeAll(element.name)
    return true
  }

  /// The element's own lists with what the global `attributes` list already says taken out:
  /// no attribute allowed twice, and only globally allowed ones removed.
  private func withoutGloballyAllowed(_ element: SanitizerElement) -> SanitizerElement {
    let global = attributes ?? []
    var result = element
    if let local = element.attributes {
      result.attributes = local.uniqued.filter { !global.contains($0) }
      if dataAttributes == true { result.attributes?.removeAll(where: \.isCustomDataAttribute) }
    }
    if let removed = element.removeAttributes {
      result.removeAttributes = removed.uniqued.filter(global.contains)
    }
    return result
  }

  /// The element's own lists with what the global `removeAttributes` list already says taken
  /// out, and an allow list made exclusive of the element's own remove list.
  private func withoutGloballyRemoved(_ element: SanitizerElement) -> SanitizerElement {
    let global = removeAttributes ?? []
    var result = element
    if let local = element.attributes {
      let removed = element.removeAttributes ?? []
      result.attributes = local.uniqued.filter { !removed.contains($0) && !global.contains($0) }
      result.removeAttributes = nil
    } else if let removed = element.removeAttributes {
      result.removeAttributes = removed.uniqued.filter { !global.contains($0) }
    }
    return result
  }

  /// `removeElement(element)`: "remove an element".
  ///
  /// https://html.spec.whatwg.org/#remove-an-element-from-sanitizer-config
  public mutating func removeElement(_ input: SanitizerNameInput) -> Bool {
    let name = SanitizerName(canonicalizingElement: input)
    let modified = replaceWithChildrenElements.removeAll(name)
    if elements != nil {
      guard elements?.contains(where: { $0.name == name }) == true else { return modified }
      elements?.removeAll { $0.name == name }
      return true
    }
    if removeElements?.contains(name) == true { return modified }
    removeElements = (removeElements ?? []) + [name]
    return true
  }

  /// `replaceElementWithChildren(element)`.
  ///
  /// https://html.spec.whatwg.org/#dom-sanitizer-replaceelementwithchildren
  public mutating func replaceElementWithChildren(_ input: SanitizerNameInput) -> Bool {
    let name = SanitizerName(canonicalizingElement: input)
    if SanitizerConstants.nonReplaceableElements.contains(name) { return false }
    var modified = elements?.contains(where: { $0.name == name }) == true
    elements?.removeAll { $0.name == name }
    if removeElements.removeAll(name) { modified = true }
    guard replaceWithChildrenElements?.contains(name) == true else {
      replaceWithChildrenElements = (replaceWithChildrenElements ?? []) + [name]
      return true
    }
    return modified
  }
}

extension Optional where Wrapped == [SanitizerName] {
  /// "Remove" `name` from the list when it is there: whether anything was removed.
  mutating func removeAll(_ name: SanitizerName) -> Bool {
    guard let list = self, list.contains(name) else { return false }
    self = list.filter { $0 != name }
    return true
  }
}

extension Array where Element: Hashable {
  /// "Create a set" from the list: each item once, where it first appears.
  ///
  /// https://infra.spec.whatwg.org/#set-create
  var uniqued: [Element] {
    var seen = Set<Element>()
    return filter { seen.insert($0).inserted }
  }
}
