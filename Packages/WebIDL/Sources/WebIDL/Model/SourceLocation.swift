/// Where something starts in an IDL source text, for error messages.
public struct SourceLocation: Sendable, Codable, Hashable, CustomStringConvertible {
  /// The name the source was parsed under, such as `dom.idl`.
  public var sourceName: String

  /// The line, counting from 1. Lines end at a line feed.
  public var line: Int

  /// The column, counting from 1, in Unicode scalar values.
  public var column: Int

  public init(sourceName: String, line: Int, column: Int) {
    self.sourceName = sourceName
    self.line = line
    self.column = column
  }

  public var description: String { "\(sourceName):\(line):\(column)" }
}
