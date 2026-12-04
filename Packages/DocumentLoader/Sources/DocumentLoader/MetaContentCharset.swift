import TextEncoding

/// The HTML standard's "algorithm for extracting a character encoding from a meta element":
/// finds `charset=` in the value of a `meta` element's `content` attribute.
///
/// It is deliberately not HTTP's parameter syntax: single quotes count, and there are no
/// backslash escapes.
///
/// https://html.spec.whatwg.org/#algorithm-for-extracting-a-character-encoding-from-a-meta-element
enum MetaContentCharset {
  /// The encoding `content` names, or `nil` for "nothing" (and for a label that is not an
  /// encoding, where getting an encoding fails).
  static func encoding(in content: String) -> Encoding? {
    let scalars = Array(content.unicodeScalars)
    var position = 0
    while let wordEnd = endOfWordCharset(in: scalars, from: position) {
      position = wordEnd
      skipASCIIWhitespace(in: scalars, at: &position)
      guard position < scalars.count, scalars[position] == "=" else { continue }
      position += 1
      skipASCIIWhitespace(in: scalars, at: &position)
      return value(in: scalars, at: position)
    }
    return nil
  }

  /// Step 6: what follows the equals sign and any whitespace.
  private static func value(in scalars: [Unicode.Scalar], at start: Int) -> Encoding? {
    guard start < scalars.count else { return nil }
    let first = scalars[start]
    if first == "\"" || first == "'" {
      let rest = scalars[(start + 1)...]
      guard let closing = rest.firstIndex(of: first) else { return nil }
      return encoding(named: rest[..<closing])
    }
    let rest = scalars[start...]
    let end = rest.firstIndex { isASCIIWhitespace($0) || $0 == ";" } ?? scalars.count
    return encoding(named: scalars[start..<end])
  }

  /// The index just past the first ASCII case-insensitive "charset" at or after `start`.
  private static func endOfWordCharset(in scalars: [Unicode.Scalar], from start: Int) -> Int? {
    let word = Array("charset".unicodeScalars)
    var index = start
    while index + word.count <= scalars.count {
      let candidate = scalars[index..<(index + word.count)]
      if zip(candidate, word).allSatisfy({ asciiLowercased($0) == $1 }) {
        return index + word.count
      }
      index += 1
    }
    return nil
  }

  private static func encoding(named label: ArraySlice<Unicode.Scalar>) -> Encoding? {
    var name = String.UnicodeScalarView()
    name.append(contentsOf: label)
    return Encoding(label: String(name))
  }

  private static func skipASCIIWhitespace(in scalars: [Unicode.Scalar], at position: inout Int) {
    while position < scalars.count, isASCIIWhitespace(scalars[position]) {
      position += 1
    }
  }

  /// U+0009 TAB, U+000A LF, U+000C FF, U+000D CR, or U+0020 SPACE.
  ///
  /// https://infra.spec.whatwg.org/#ascii-whitespace
  static func isASCIIWhitespace(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar {
    case "\u{09}", "\u{0A}", "\u{0C}", "\u{0D}", "\u{20}": true
    default: false
    }
  }

  private static func asciiLowercased(_ scalar: Unicode.Scalar) -> Unicode.Scalar {
    guard ("A"..."Z").contains(scalar) else { return scalar }
    return Unicode.Scalar(UInt8(scalar.value) + 0x20)
  }
}
