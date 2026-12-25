/// A canonical `SanitizerConfig`: what a `Sanitizer` object holds as its configuration, and
/// what the HTML parser sanitizes with. Each list is there or not, as the dictionary's members
/// exist or not; `comments` and `javascriptURLs` are always there.
///
/// It is made by configuring from a `SanitizerConfigInput` (canonicalized, then checked for
/// validity), changed by the `Sanitizer` methods, which keep it valid, and read back sorted by
/// ``sortedForGet``.
///
/// https://html.spec.whatwg.org/#html-sanitization
public struct SanitizerConfig: Sendable, Hashable {
  public internal(set) var elements: [SanitizerElement]?
  public internal(set) var removeElements: [SanitizerName]?
  public internal(set) var replaceWithChildrenElements: [SanitizerName]?
  public internal(set) var processingInstructions: [String]?
  public internal(set) var removeProcessingInstructions: [String]?
  public internal(set) var attributes: [SanitizerName]?
  public internal(set) var removeAttributes: [SanitizerName]?
  public internal(set) var comments: Bool
  public internal(set) var dataAttributes: Bool?
  public internal(set) var javascriptURLs: Bool

  /// "Configure" a sanitizer: `input` canonicalized with `permissiveDefaults`, or nil when the
  /// result is not valid, where the constructor throws a `TypeError`.
  ///
  /// https://html.spec.whatwg.org/#configure-a-sanitizer
  public init?(configuring input: SanitizerConfigInput, permissiveDefaults: Bool) {
    self.init(canonicalizing: input, permissiveDefaults: permissiveDefaults)
    guard isValid else { return nil }
  }

  /// "Canonicalize the configuration".
  ///
  /// https://html.spec.whatwg.org/#canonicalize-the-configuration
  init(canonicalizing input: SanitizerConfigInput, permissiveDefaults: Bool) {
    let canonicalNames = { (names: [SanitizerNameInput]) in
      names.map { SanitizerName(canonicalizing: $0) }
    }
    let canonicalElements = { (names: [SanitizerNameInput]) in
      names.map { SanitizerName(canonicalizingElement: $0) }
    }
    elements = input.elements.map { $0.map(SanitizerElement.init(canonicalizing:)) }
    removeElements = input.removeElements.map(canonicalElements)
    if input.elements == nil, input.removeElements == nil { removeElements = [] }
    replaceWithChildrenElements = input.replaceWithChildrenElements.map(canonicalElements)
    processingInstructions = input.processingInstructions
    removeProcessingInstructions = input.removeProcessingInstructions
    if input.processingInstructions == nil, input.removeProcessingInstructions == nil {
      if permissiveDefaults {
        removeProcessingInstructions = []
      } else {
        processingInstructions = []
      }
    }
    attributes = input.attributes.map(canonicalNames)
    removeAttributes = input.removeAttributes.map(canonicalNames)
    if input.attributes == nil, input.removeAttributes == nil { removeAttributes = [] }
    comments = input.comments ?? permissiveDefaults
    dataAttributes = input.dataAttributes
    if input.attributes != nil, input.dataAttributes == nil { dataAttributes = permissiveDefaults }
    javascriptURLs = input.javascriptURLs ?? permissiveDefaults
  }
}
