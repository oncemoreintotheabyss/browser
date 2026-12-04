/// An atomic inline placed on a line.
public struct LineAtomicInline: Sendable, Hashable {
  /// The object, as the paragraph gave it.
  public var atomicInline: AtomicInline

  /// The index, in ``Paragraph/spans``, of the span that holds the object.
  public var spanIndex: Int

  /// How far the object's left margin edge is from the left edge of the
  /// line's content.
  public var offset: Double

  /// The object's embedding level from the Unicode Bidirectional
  /// Algorithm, in which it is a neutral character.
  public var bidiLevel: UInt8

  /// Creates a placed atomic inline.
  public init(atomicInline: AtomicInline, spanIndex: Int, offset: Double, bidiLevel: UInt8) {
    self.atomicInline = atomicInline
    self.spanIndex = spanIndex
    self.offset = offset
    self.bidiLevel = bidiLevel
  }
}
