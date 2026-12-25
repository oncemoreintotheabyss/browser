/// Whether a canonical configuration is valid: no list both allows and removes, nothing is
/// listed twice, and no element that must stay is replaced with its children.
///
/// https://html.spec.whatwg.org/#dom-sanitizerconfig-valid
extension SanitizerConfig {
  var isValid: Bool {
    guard elements == nil || removeElements == nil,
      processingInstructions == nil || removeProcessingInstructions == nil,
      attributes == nil || removeAttributes == nil
    else { return false }
    let elementNames = elements.map { $0.map(\.name) } ?? removeElements ?? []
    guard !elementNames.hasDuplicates,
      !(replaceWithChildrenElements?.hasDuplicates ?? false),
      !(processingInstructions ?? removeProcessingInstructions ?? []).hasDuplicates,
      !(attributes ?? removeAttributes ?? []).hasDuplicates
    else { return false }
    if let replaced = replaceWithChildrenElements {
      guard !replaced.contains(where: SanitizerConstants.nonReplaceableElements.contains),
        !replaced.intersects(elementNames)
      else { return false }
    }
    if let attributes {
      return hasValidLocalLists(globallyAllowed: attributes)
    }
    return hasValidLocalLists(globallyRemoved: removeAttributes ?? []) && dataAttributes == nil
  }

  /// With a global `attributes` list: no element's own lists repeat themselves or it, its
  /// remove list is a subset of it, and no allow list names a custom data attribute when
  /// `dataAttributes` allows them all.
  private func hasValidLocalLists(globallyAllowed: [SanitizerName]) -> Bool {
    let allowsData = dataAttributes == true
    if allowsData, globallyAllowed.contains(where: \.isCustomDataAttribute) { return false }
    return (elements ?? []).allSatisfy { element in
      let local = element.attributes ?? []
      let removed = element.removeAttributes ?? []
      return !local.hasDuplicates && !removed.hasDuplicates
        && !globallyAllowed.intersects(local)
        && removed.allSatisfy(globallyAllowed.contains)
        && !(allowsData && local.contains(where: \.isCustomDataAttribute))
    }
  }

  /// With a global `removeAttributes` list: no element has both lists of its own, and none
  /// repeats itself or the global list.
  private func hasValidLocalLists(globallyRemoved: [SanitizerName]) -> Bool {
    (elements ?? []).allSatisfy { element in
      guard element.attributes == nil || element.removeAttributes == nil else { return false }
      let local = element.attributes ?? []
      let removed = element.removeAttributes ?? []
      return !local.hasDuplicates && !removed.hasDuplicates
        && !globallyRemoved.intersects(local) && !globallyRemoved.intersects(removed)
    }
  }
}

extension Array where Element: Hashable {
  /// Whether an item is in the list twice.
  ///
  /// https://html.spec.whatwg.org/#list-has-duplicates
  var hasDuplicates: Bool { Set(self).count != count }

  /// Whether the two lists share an item: their intersection is not empty.
  func intersects(_ other: [Element]) -> Bool {
    !Set(self).isDisjoint(with: other)
  }
}
