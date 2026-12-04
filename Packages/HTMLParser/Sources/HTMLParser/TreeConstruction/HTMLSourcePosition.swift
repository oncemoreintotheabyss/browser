/// A place in the parsed text, counted the way ``HTMLParseError`` counts: a one-based line
/// after newline normalization, and a one-based column in UTF-16 code units.
public struct HTMLSourcePosition: Equatable, Sendable {
  public var line: Int
  public var column: Int

  public init(line: Int, column: Int) {
    self.line = line
    self.column = column
  }
}
