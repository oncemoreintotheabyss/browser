import TextEncoding

/// The HTML standard's "prescan a byte stream to determine its encoding": a light pass over the
/// first bytes of a document that looks for `<meta charset>` and
/// `<meta http-equiv="content-type" content="…; charset=…">`, skipping comments and the
/// attributes of other tags.
///
/// The end condition is the standard's suggestion: only the first 1024 bytes are scanned, except
/// that a `meta` tag that starts in them is read to its end, as WebKit and Blink read the token
/// that crosses the limit. When the scan runs out of bytes, the result is that of "get an XML
/// encoding", which reads an XML declaration to its end however far that is, as browsers do.
///
/// https://html.spec.whatwg.org/multipage/parsing.html#prescan-a-byte-stream-to-determine-its-encoding
struct Prescan {
  /// How many bytes are scanned: the standard encourages user agents to prescan only the first
  /// 1024 bytes, which is also where conforming documents must put their declaration.
  static let byteLimit = 1024

  /// Thrown when the position goes past the last byte that may be scanned.
  struct OutOfBytes: Error {}

  let bytes: [UInt8]
  var position = 0

  /// The index past the last byte that may be scanned: the limit, or the end of the input
  /// while a `meta` tag that started before the limit is read.
  var end: Int

  /// The encoding the first bytes of `bytes` declare, or `nil` for failure.
  static func encoding(of bytes: some Collection<UInt8>) -> Encoding? {
    let all = Array(bytes)
    var prescan = Prescan(bytes: all, end: min(all.count, byteLimit))
    do {
      return try prescan.run()
    } catch {
      return XMLEncodingDeclaration.encoding(in: all)
    }
  }

  /// Steps 1 to 6. Only ever stops by returning an encoding or by running out of bytes.
  mutating func run() throws(OutOfBytes) -> Encoding {
    if starts(with: [0x3C, 0x00, 0x3F, 0x00, 0x78, 0x00]) { return .utf16LE }
    if starts(with: [0x00, 0x3C, 0x00, 0x3F, 0x00, 0x78]) { return .utf16BE }
    while true {
      if let encoding = try step() { return encoding }
      position += 1
    }
  }

  /// The step labeled "loop", up to but not including "next byte".
  private mutating func step() throws(OutOfBytes) -> Encoding? {
    guard try current() == ASCII.lessThan else { return nil }
    if starts(with: Array("<!--".utf8)) {
      try skipComment()
    } else if startsMetaTag() {
      position += 5
      end = bytes.count
      defer { end = min(bytes.count, Self.byteLimit) }
      return try metaEncoding()
    } else if startsTag() {
      try skipTag()
    } else if starts(with: Array("<!".utf8)) || starts(with: Array("</".utf8))
      || starts(with: Array("<?".utf8))
    {
      try advance(to: { $0 == ASCII.greaterThan })
    }
    return nil
  }

  /// Advances to the first `>` that ends a `-->`, where the dashes may be those of the `<!--`.
  private mutating func skipComment() throws(OutOfBytes) {
    position += 4
    while true {
      if try current() == ASCII.greaterThan, bytes[position - 1] == ASCII.hyphen,
        bytes[position - 2] == ASCII.hyphen
      {
        return
      }
      position += 1
    }
  }

  /// `<` and an optional `/` and an ASCII letter: skips the name and every attribute.
  private mutating func skipTag() throws(OutOfBytes) {
    try advance(to: { ASCII.isWhitespace($0) || $0 == ASCII.greaterThan })
    while try attribute() != nil {}
  }

  /// A case-insensitive `<meta` followed by whitespace or `/`, which may run past the limit.
  private func startsMetaTag() -> Bool {
    let name = Array("meta".utf8)
    guard position + 5 < bytes.count else { return false }
    for (offset, letter) in name.enumerated()
    where ASCII.lowercased(bytes[position + 1 + offset]) != letter {
      return false
    }
    let next = bytes[position + 5]
    return ASCII.isWhitespace(next) || next == ASCII.solidus
  }

  /// `<`, then optionally `/`, then an ASCII letter.
  private func startsTag() -> Bool {
    var index = position + 1
    if index < end, bytes[index] == ASCII.solidus { index += 1 }
    return index < end && ASCII.isLetter(bytes[index])
  }

  func starts(with prefix: [UInt8]) -> Bool {
    position + prefix.count <= end
      && bytes[position..<(position + prefix.count)].elementsEqual(prefix)
  }

  func current() throws(OutOfBytes) -> UInt8 {
    guard position < end else { throw OutOfBytes() }
    return bytes[position]
  }

  /// Moves the position to the next byte for which `isTarget` holds, starting at the current one.
  mutating func advance(to isTarget: (UInt8) -> Bool) throws(OutOfBytes) {
    while try !isTarget(current()) {
      position += 1
    }
  }
}
