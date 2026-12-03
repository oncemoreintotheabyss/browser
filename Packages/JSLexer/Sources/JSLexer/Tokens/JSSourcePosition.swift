/// A place in ECMAScript source text.
public struct JSSourcePosition: Sendable, Hashable {
  /// Offset from the start of the source, in UTF-8 code units.
  public var utf8Offset: Int

  /// Line number, starting at 1. Every `LineTerminatorSequence` starts a new line, wherever it appears,
  /// including inside comments, string literals, and templates.
  public var line: Int

  /// Offset from the start of the line, in UTF-8 code units, starting at 0.
  public var utf8Column: Int

  public init(utf8Offset: Int, line: Int, utf8Column: Int) {
    self.utf8Offset = utf8Offset
    self.line = line
    self.utf8Column = utf8Column
  }
}
