/// A `SanitizerConfig` dictionary, as a script gives one after Web IDL has converted it and as
/// `get()` gives one back: each member there or not. A processing instruction is its target,
/// whether a script gave it as a string or as a `SanitizerProcessingInstruction`.
///
/// https://html.spec.whatwg.org/#sanitizerconfig
public struct SanitizerDictionary: Sendable, Hashable {
  public var elements: [SanitizerElementDictionary]?
  public var removeElements: [SanitizerItem]?
  public var replaceWithChildrenElements: [SanitizerItem]?
  public var processingInstructions: [String]?
  public var removeProcessingInstructions: [String]?
  public var attributes: [SanitizerItem]?
  public var removeAttributes: [SanitizerItem]?
  public var comments: Bool?
  public var dataAttributes: Bool?
  public var javascriptURLs: Bool?

  public init(
    elements: [SanitizerElementDictionary]? = nil,
    removeElements: [SanitizerItem]? = nil,
    replaceWithChildrenElements: [SanitizerItem]? = nil,
    processingInstructions: [String]? = nil,
    removeProcessingInstructions: [String]? = nil,
    attributes: [SanitizerItem]? = nil,
    removeAttributes: [SanitizerItem]? = nil,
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
}
