import TextEncoding

/// The start of a document read as ASCII before its encoding is known, far enough to find the
/// encoding its XML declaration names: one byte per character, or one UTF-16 code unit when
/// the bytes are UTF-16, up to the first `>` or the first character outside ASCII.
///
/// It only finds the name. The declaration's grammar is checked later, on the decoded text, by
/// XMLSyntax's `XMLTokenizer`.
struct XMLDeclarationPrefix {
  private var characters: [UInt8] = []

  init(_ body: ArraySlice<UInt8>, encoding: Encoding?) {
    let width = encoding == .utf16LE || encoding == .utf16BE ? 2 : 1
    var index = body.startIndex
    while index + width <= body.endIndex {
      let unit = Self.codeUnit(body, at: index, encoding: encoding)
      guard unit < 0x80 else { return }
      characters.append(UInt8(unit))
      if unit == UInt16(UInt8(ascii: ">")) { return }
      index += width
    }
  }

  private static func codeUnit(
    _ body: ArraySlice<UInt8>,
    at index: Int,
    encoding: Encoding?
  ) -> UInt16 {
    switch encoding {
    case .utf16BE: UInt16(body[index]) << 8 | UInt16(body[index + 1])
    case .utf16LE: UInt16(body[index + 1]) << 8 | UInt16(body[index])
    default: UInt16(body[index])
    }
  }

  /// The value of the declaration's `encoding` pseudo-attribute, when the text starts with an
  /// XML declaration that has one.
  var encodingLabel: String? {
    guard characters.starts(with: Array("<?xml".utf8)), characters.count > 5,
      Self.isWhitespace(characters[5]),
      let end = characters.firstRange(of: Array("?>".utf8)),
      let name = characters[..<end.lowerBound].firstRange(of: Array("encoding".utf8))
    else { return nil }
    var rest = characters[name.upperBound..<end.lowerBound].drop(while: Self.isWhitespace)
    guard rest.popFirst() == UInt8(ascii: "=") else { return nil }
    rest = rest.drop(while: Self.isWhitespace)
    guard let quote = rest.popFirst(), quote == UInt8(ascii: "\"") || quote == UInt8(ascii: "'"),
      let close = rest.firstIndex(of: quote)
    else { return nil }
    return String(decoding: rest[..<close], as: UTF8.self)
  }

  private static func isWhitespace(_ character: UInt8) -> Bool {
    [0x20, 0x09, 0x0A, 0x0D].contains(character)
  }
}
