/// A parse error found while tokenizing, and where in the input it was found.
///
/// Parse errors never stop the tokenizer: the specification defines how to carry on after
/// each one. They exist for conformance checkers and developer tools.
public struct HTMLParseError: Equatable, Sendable {
  public var code: HTMLParseErrorCode

  /// One-based line number. Lines are counted after newline normalization, so CR LF is one
  /// line break.
  public var line: Int

  /// One-based column, counted in UTF-16 code units from the start of the line, which is how
  /// JavaScript-facing tools count: a code point outside the Basic Multilingual Plane is two
  /// columns wide.
  public var column: Int

  public init(code: HTMLParseErrorCode, line: Int, column: Int) {
    self.code = code
    self.line = line
    self.column = column
  }
}
