/// A place in the parsed text.
public struct XMLSourcePosition: Hashable, Sendable {
  /// One-based line. Lines are counted after line-end normalization, so CR LF is one break.
  public var line: Int

  /// One-based column, in UTF-16 code units from the start of the line, as HTMLParser and
  /// JavaScript-facing tools count.
  public var column: Int

  /// Zero-based offset in bytes of the text's UTF-8 encoding.
  public var offset: Int

  public init(line: Int, column: Int, offset: Int) {
    self.line = line
    self.column = column
    self.offset = offset
  }

  /// The start of the text.
  public static let start = XMLSourcePosition(line: 1, column: 1, offset: 0)

  /// The end of `text`, counted as the parser counts: where an error found after it is.
  public init(atEndOf text: String) {
    var scanner = XMLScanner(text)
    while scanner.advance() != nil {}
    self = scanner.position
  }
}
