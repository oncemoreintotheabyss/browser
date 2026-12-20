/// Infra's code point substrings: the part of a string between two positions counted in code
/// points, so that a surrogate pair is never split.
///
/// https://infra.spec.whatwg.org/#code-point-substring
extension String {
  /// The code point substring from `start` with length `length`.
  ///
  /// https://infra.spec.whatwg.org/#code-point-substring
  public func codePointSubstring(from start: Int, length: Int) -> String {
    precondition(start >= 0 && length >= 0, "A substring's start and length are nonnegative.")
    let scalars = unicodeScalars
    let lower = scalars.index(scalars.startIndex, offsetBy: start, limitedBy: scalars.endIndex)
    let upper = lower.flatMap { scalars.index($0, offsetBy: length, limitedBy: scalars.endIndex) }
    guard let lower, let upper else { preconditionFailure("A substring ends within the string.") }
    return String(scalars[lower..<upper])
  }

  /// The code point substring from `start` to `end`.
  ///
  /// https://infra.spec.whatwg.org/#code-point-substring-by-positions
  public func codePointSubstring(from start: Int, to end: Int) -> String {
    codePointSubstring(from: start, length: end - start)
  }

  /// The code point substring from `start` to the end of the string.
  ///
  /// https://infra.spec.whatwg.org/#code-point-substring-to-the-end-of-the-string
  public func codePointSubstring(from start: Int) -> String {
    codePointSubstring(from: start, to: unicodeScalars.count)
  }
}
