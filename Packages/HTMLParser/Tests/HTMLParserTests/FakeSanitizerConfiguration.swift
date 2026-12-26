import HTMLParser

/// A parser sanitizer configuration made of plain lists of names, standing in for the real
/// one, which another package owns. Names match in any namespace.
struct FakeSanitizerConfiguration: HTMLSanitizerConfiguration {
  var removedElements: Set<String> = []
  var replacedElements: Set<String> = []
  var removedAttributes: Set<String> = []
  var allowsComments = true
  var allowedProcessingInstructionTargets: Set<String> = []

  func action(forElementNamed localName: String, namespace: HTMLNamespace) -> HTMLSanitizerAction {
    if replacedElements.contains(localName) { return .replaceWithChildren }
    if removedElements.contains(localName) { return .remove }
    return .keep
  }

  func allowsAttribute(
    _ attribute: HTMLTreeAttribute,
    onElementNamed localName: String,
    namespace: HTMLNamespace
  ) -> Bool {
    !removedAttributes.contains(attribute.localName)
  }

  func allowsProcessingInstruction(target: String) -> Bool {
    allowedProcessingInstructionTargets.contains(target)
  }
}
