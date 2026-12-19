import Infra

/// The byte-level text operations the cookie algorithms are written in.
extension Collection<UInt8> {
  /// Without leading and trailing WSP (space and horizontal tab).
  var trimmingWhitespace: [UInt8] {
    let isWhitespace: (UInt8) -> Bool = { $0 == 0x20 || $0 == 0x09 }
    let start = drop(while: isWhitespace)
    return Array(start.reversed().drop(while: isWhitespace).reversed())
  }

  /// Whether these bytes begin with `text`, ASCII letters compared case-insensitively.
  func hasPrefixIgnoringASCIICase(_ text: String) -> Bool {
    let prefix = text.utf8
    return count >= prefix.count && self.prefix(prefix.count).isByteCaseInsensitiveMatch(prefix)
  }

  /// Whether any byte is a CTL other than horizontal tab: %x00-08 / %x0A-1F / %x7F.
  var containsControlOtherThanTab: Bool {
    contains { ($0 <= 0x1F && $0 != 0x09) || $0 == 0x7F }
  }

  /// The bytes before the first `separator` and the bytes after it, or nil
  /// when there is no `separator`.
  func split(atFirst separator: UInt8) -> (before: SubSequence, after: SubSequence)? {
    guard let index = firstIndex(of: separator) else { return nil }

    return (self[..<index], self[self.index(after: index)...])
  }
}
