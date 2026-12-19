/// Infra's "collect a sequence of code points" and "skip ASCII whitespace", which read a
/// string from a position variable that they advance.
///
/// https://infra.spec.whatwg.org/#collect-a-sequence-of-code-points
extension String.UnicodeScalarView {
  /// The code points from `position` for as long as `condition` holds; `position` ends after
  /// the last of them.
  ///
  /// https://infra.spec.whatwg.org/#collect-a-sequence-of-code-points
  public func collect(from position: inout Index, while condition: (Unicode.Scalar) -> Bool)
    -> String
  {
    let start = position
    while position < endIndex, condition(self[position]) {
      position = index(after: position)
    }
    return String(self[start..<position])
  }

  /// Moves `position` past any ASCII whitespace.
  ///
  /// https://infra.spec.whatwg.org/#skip-ascii-whitespace
  public func skipASCIIWhitespace(from position: inout Index) {
    _ = collect(from: &position, while: \.isASCIIWhitespace)
  }
}
