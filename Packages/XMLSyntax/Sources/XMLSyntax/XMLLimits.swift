/// The hard limits that bound what parsing a hostile document can cost.
///
/// Exceeding any of them is a fatal error. The defaults, and why each is
/// what it is, are recorded in the package's `decisions/`.
public struct XMLLimits: Sendable, Equatable {
  /// The most elements open at once.
  public var nestingDepth: Int

  /// The most attributes on one start tag.
  public var attributesPerElement: Int

  /// The longest name, in bytes of UTF-8.
  public var nameLength: Int

  /// The longest text run, attribute value, comment, CDATA section, or
  /// processing instruction, in bytes of UTF-8.
  public var contentLength: Int

  /// The most references to declared entities expanded in one document.
  public var entityExpansions: Int

  /// The most entities being expanded inside one another.
  public var entityNesting: Int

  /// Bytes of expanded entity text allowed before the amplification
  /// limit applies.
  public var amplificationThreshold: Int

  /// Past the threshold, the most expanded entity text allowed per byte
  /// of input read.
  public var amplificationRatio: Int

  public init(
    nestingDepth: Int = 2048,
    attributesPerElement: Int = 4096,
    nameLength: Int = 50_000,
    contentLength: Int = 100_000_000,
    entityExpansions: Int = 1_000_000,
    entityNesting: Int = 40,
    amplificationThreshold: Int = 8 * 1024 * 1024,
    amplificationRatio: Int = 100
  ) {
    self.nestingDepth = nestingDepth
    self.attributesPerElement = attributesPerElement
    self.nameLength = nameLength
    self.contentLength = contentLength
    self.entityExpansions = entityExpansions
    self.entityNesting = entityNesting
    self.amplificationThreshold = amplificationThreshold
    self.amplificationRatio = amplificationRatio
  }
}
