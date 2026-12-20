/// Infra's code unit substrings: the part of a string between two positions counted in UTF-16
/// code units, as JavaScript counts them.
///
/// A `String` cannot hold a lone surrogate, so a position that falls between the two halves
/// of a surrogate pair leaves U+FFFD where the half would be.
///
/// https://infra.spec.whatwg.org/#code-unit-substring
extension String {
  /// The code unit substring from `start` with length `length`.
  ///
  /// https://infra.spec.whatwg.org/#code-unit-substring
  public func codeUnitSubstring(from start: Int, length: Int) -> String {
    precondition(start >= 0 && length >= 0, "A substring's start and length are nonnegative.")
    precondition(start + length <= utf16.count, "A substring ends within the string.")
    let lower = utf16.index(utf16.startIndex, offsetBy: start)
    let upper = utf16.index(lower, offsetBy: length)
    return String(decoding: utf16[lower..<upper], as: UTF16.self)
  }

  /// The code unit substring from `start` to `end`.
  ///
  /// https://infra.spec.whatwg.org/#code-unit-substring-by-positions
  public func codeUnitSubstring(from start: Int, to end: Int) -> String {
    codeUnitSubstring(from: start, length: end - start)
  }

  /// The code unit substring from `start` to the end of the string.
  ///
  /// https://infra.spec.whatwg.org/#code-unit-substring-to-the-end-of-the-string
  public func codeUnitSubstring(from start: Int) -> String {
    codeUnitSubstring(from: start, to: utf16.count)
  }
}
