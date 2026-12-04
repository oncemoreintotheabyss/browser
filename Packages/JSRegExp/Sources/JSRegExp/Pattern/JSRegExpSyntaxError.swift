/// A regular expression that is not valid: an early error of ECMA-262 22.2.1.1 or B.1.2.1, or a
/// pattern the grammar cannot derive.
public struct JSRegExpSyntaxError: Error, Sendable, Hashable {
  /// What is wrong, for people to read.
  public var message: String

  /// Where the error was found: an index into the pattern's characters, which are code units for
  /// a pattern without `u` or `v` and code points for one with either.
  public var offset: Int

  public init(message: String, offset: Int) {
    self.message = message
    self.offset = offset
  }
}
