/// A `SanitizerConfig` dictionary as a script gives it, after Web IDL has converted it: each
/// member there or not. A processing instruction is its target, whether it was given as a
/// string or as a `SanitizerProcessingInstruction`.
///
/// https://html.spec.whatwg.org/#sanitizerconfig
public struct SanitizerConfigInput: Sendable, Hashable {
  public var elements: [SanitizerElementInput]?
  public var removeElements: [SanitizerNameInput]?
  public var replaceWithChildrenElements: [SanitizerNameInput]?
  public var processingInstructions: [String]?
  public var removeProcessingInstructions: [String]?
  public var attributes: [SanitizerNameInput]?
  public var removeAttributes: [SanitizerNameInput]?
  public var comments: Bool?
  public var dataAttributes: Bool?
  public var javascriptURLs: Bool?

  public init(
    elements: [SanitizerElementInput]? = nil,
    removeElements: [SanitizerNameInput]? = nil,
    replaceWithChildrenElements: [SanitizerNameInput]? = nil,
    processingInstructions: [String]? = nil,
    removeProcessingInstructions: [String]? = nil,
    attributes: [SanitizerNameInput]? = nil,
    removeAttributes: [SanitizerNameInput]? = nil,
    comments: Bool? = nil,
    dataAttributes: Bool? = nil,
    javascriptURLs: Bool? = nil
  ) {
    self.elements = elements
    self.removeElements = removeElements
    self.replaceWithChildrenElements = replaceWithChildrenElements
    self.processingInstructions = processingInstructions
    self.removeProcessingInstructions = removeProcessingInstructions
    self.attributes = attributes
    self.removeAttributes = removeAttributes
    self.comments = comments
    self.dataAttributes = dataAttributes
    self.javascriptURLs = javascriptURLs
  }

  /// A configuration as a dictionary again, as `get()` gives it and as "get a sanitizer
  /// config from options" configures a new `Sanitizer` from a `Sanitizer`'s.
  public init(_ config: SanitizerConfig) {
    self.init(
      elements: config.elements.map { $0.map(SanitizerElementInput.init) },
      removeElements: config.removeElements.map { $0.map(SanitizerNameInput.init) },
      replaceWithChildrenElements: config.replaceWithChildrenElements.map {
        $0.map(SanitizerNameInput.init)
      },
      processingInstructions: config.processingInstructions,
      removeProcessingInstructions: config.removeProcessingInstructions,
      attributes: config.attributes.map { $0.map(SanitizerNameInput.init) },
      removeAttributes: config.removeAttributes.map { $0.map(SanitizerNameInput.init) },
      comments: config.comments,
      dataAttributes: config.dataAttributes,
      javascriptURLs: config.javascriptURLs)
  }
}
