import ScriptEngineInterface
import WebSecurity

// Conversions between ScriptEngineInterface's sanitizer dictionaries and this package's
// configuration input, member for member.

extension SanitizerNameInput {
  init(_ item: SanitizerItem) {
    switch item {
    case .string(let name): self = .string(name)
    case .dictionary(let name, let namespace): self = .dictionary(name: name, namespace: namespace)
    }
  }
}

extension SanitizerItem {
  init(_ input: SanitizerNameInput) {
    switch input {
    case .string(let name): self = .string(name)
    case .dictionary(let name, let namespace): self = .dictionary(name: name, namespace: namespace)
    }
  }
}

extension SanitizerElementInput {
  init(_ element: SanitizerElementDictionary) {
    self.init(
      name: SanitizerNameInput(element.name),
      attributes: element.attributes?.map(SanitizerNameInput.init),
      removeAttributes: element.removeAttributes?.map(SanitizerNameInput.init))
  }
}

extension SanitizerElementDictionary {
  init(_ element: SanitizerElementInput) {
    self.init(
      name: SanitizerItem(element.name),
      attributes: element.attributes?.map(SanitizerItem.init),
      removeAttributes: element.removeAttributes?.map(SanitizerItem.init))
  }
}

extension SanitizerConfigInput {
  init(_ dictionary: SanitizerDictionary) {
    self.init(
      elements: dictionary.elements?.map(SanitizerElementInput.init),
      removeElements: dictionary.removeElements?.map(SanitizerNameInput.init),
      replaceWithChildrenElements: dictionary.replaceWithChildrenElements?.map(
        SanitizerNameInput.init),
      processingInstructions: dictionary.processingInstructions,
      removeProcessingInstructions: dictionary.removeProcessingInstructions,
      attributes: dictionary.attributes?.map(SanitizerNameInput.init),
      removeAttributes: dictionary.removeAttributes?.map(SanitizerNameInput.init),
      comments: dictionary.comments, dataAttributes: dictionary.dataAttributes,
      javascriptURLs: dictionary.javascriptURLs)
  }
}

extension SanitizerDictionary {
  init(_ input: SanitizerConfigInput) {
    self.init(
      elements: input.elements?.map(SanitizerElementDictionary.init),
      removeElements: input.removeElements?.map(SanitizerItem.init),
      replaceWithChildrenElements: input.replaceWithChildrenElements?.map(SanitizerItem.init),
      processingInstructions: input.processingInstructions,
      removeProcessingInstructions: input.removeProcessingInstructions,
      attributes: input.attributes?.map(SanitizerItem.init),
      removeAttributes: input.removeAttributes?.map(SanitizerItem.init),
      comments: input.comments, dataAttributes: input.dataAttributes,
      javascriptURLs: input.javascriptURLs)
  }
}
