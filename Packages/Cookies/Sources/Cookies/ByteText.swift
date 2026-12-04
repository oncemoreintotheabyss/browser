/// The byte-level text operations the cookie algorithms are written in.
extension Collection<UInt8> {
  /// Without leading and trailing WSP (space and horizontal tab).
  var trimmingWhitespace: [UInt8] {
    let isWhitespace: (UInt8) -> Bool = { $0 == 0x20 || $0 == 0x09 }
    let start = drop(while: isWhitespace)
    return Array(start.reversed().drop(while: isWhitespace).reversed())
  }

  /// With ASCII uppercase letters lowercased; other bytes unchanged.
  var asciiLowercased: [UInt8] {
    map { (0x41...0x5A).contains($0) ? $0 + 0x20 : $0 }
  }

  /// Whether these bytes equal `text` with ASCII letters compared case-insensitively.
  func equalsIgnoringASCIICase(_ text: String) -> Bool {
    asciiLowercased == Array(text.utf8).asciiLowercased
  }

  /// Whether these bytes begin with `text`, ASCII letters compared case-insensitively.
  func hasPrefixIgnoringASCIICase(_ text: String) -> Bool {
    let prefix = Array(text.utf8).asciiLowercased
    return count >= prefix.count && self.prefix(prefix.count).asciiLowercased == prefix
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
