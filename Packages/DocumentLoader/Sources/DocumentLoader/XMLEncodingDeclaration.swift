import TextEncoding

/// The HTML standard's "get an XML encoding": what the prescan falls back to when it runs out
/// of bytes, the `encoding` of an `<?xml … ?>` declaration at the very start.
///
/// https://html.spec.whatwg.org/multipage/parsing.html#concept-get-xml-encoding-when-sniffing
enum XMLEncodingDeclaration {
  /// The encoding the declaration at the start of `bytes` names, or `nil` for failure.
  static func encoding(in bytes: [UInt8]) -> Encoding? {
    guard bytes.starts(with: Array("<?xml".utf8)),
      let declarationEnd = bytes.firstIndex(of: ASCII.greaterThan),
      var position = firstIndex(of: Array("encoding".utf8), in: bytes[..<declarationEnd])
    else { return nil }
    position += "encoding".utf8.count
    skipSpacesAndControls(in: bytes, at: &position)
    guard position < bytes.count, bytes[position] == ASCII.equalsSign else { return nil }
    position += 1
    skipSpacesAndControls(in: bytes, at: &position)
    guard position < bytes.count else { return nil }
    let quoteMark = bytes[position]
    guard quoteMark == ASCII.quotationMark || quoteMark == ASCII.apostrophe else { return nil }
    position += 1
    guard let end = bytes[position...].firstIndex(of: quoteMark) else { return nil }
    let potentialEncoding = bytes[position..<end]
    guard !potentialEncoding.contains(where: { $0 <= 0x20 }) else { return nil }
    guard let encoding = Encoding(label: isomorphicDecoded(potentialEncoding)) else { return nil }
    return encoding == .utf16BE || encoding == .utf16LE ? .utf8 : encoding
  }

  private static func firstIndex(of word: [UInt8], in bytes: ArraySlice<UInt8>) -> Int? {
    var index = bytes.startIndex
    while index + word.count <= bytes.endIndex {
      if bytes[index..<(index + word.count)].elementsEqual(word) { return index }
      index += 1
    }
    return nil
  }

  /// Skips bytes less than or equal to 0x20: ASCII spaces and controls.
  private static func skipSpacesAndControls(in bytes: [UInt8], at position: inout Int) {
    while position < bytes.count, bytes[position] <= 0x20 {
      position += 1
    }
  }

  /// Each byte as the code point of the same value.
  private static func isomorphicDecoded(_ bytes: ArraySlice<UInt8>) -> String {
    var text = String.UnicodeScalarView()
    text.append(contentsOf: bytes.map { Unicode.Scalar($0) })
    return String(text)
  }
}
