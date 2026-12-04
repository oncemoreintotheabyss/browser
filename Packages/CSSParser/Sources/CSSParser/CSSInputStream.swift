/// The input stream of CSS Syntax Level 3, section 3.3 "Preprocessing the
/// input stream".
///
/// The stream reads UTF-8 and filters code points as they are read rather
/// than up front, so that offsets always refer to the original text:
/// CR, FF, and CR LF each read as one U+000A, and U+0000 reads as U+FFFD.
/// Surrogates cannot occur in a Swift `String`, so they need no filtering.
///
/// The EOF code point is `nil`.
struct CSSInputStream: Sendable {
  private let bytes: [UInt8]

  /// The UTF-8 offset of the next input code point.
  var offset = 0

  init(_ text: String) {
    bytes = Array(text.utf8)
  }

  /// The filtered code point that starts at `offset`, and the offset just
  /// past it. At the end of the input the code point is `nil`.
  func codePoint(at offset: Int) -> (scalar: Unicode.Scalar?, end: Int) {
    guard offset < bytes.count else { return (nil, offset) }
    let byte = bytes[offset]
    switch byte {
    case 0x00:
      return ("\u{FFFD}", offset + 1)
    case 0x0C:
      return ("\n", offset + 1)
    case 0x0D:
      let isFollowedByLineFeed = offset + 1 < bytes.count && bytes[offset + 1] == 0x0A
      return ("\n", offset + (isFollowedByLineFeed ? 2 : 1))
    case ..<0x80:
      return (Unicode.Scalar(byte), offset + 1)
    default:
      return multipleByteCodePoint(at: offset)
    }
  }

  /// Decodes a code point of two to four UTF-8 bytes. The bytes come from a
  /// `String`, so they are well formed.
  private func multipleByteCodePoint(at offset: Int) -> (scalar: Unicode.Scalar?, end: Int) {
    let leadingByte = bytes[offset]
    let length = leadingByte >= 0xF0 ? 4 : leadingByte >= 0xE0 ? 3 : 2
    guard offset + length <= bytes.count else { return ("\u{FFFD}", bytes.count) }
    var value = UInt32(leadingByte & (0xFF >> (length + 1)))
    for index in 1..<length {
      value = value << 6 | UInt32(bytes[offset + index] & 0x3F)
    }
    return (Unicode.Scalar(value) ?? "\u{FFFD}", offset + length)
  }

  /// The next input code point.
  func peek() -> Unicode.Scalar? {
    codePoint(at: offset).scalar
  }

  /// The code point after the next input code point.
  func peekSecond() -> Unicode.Scalar? {
    codePoint(at: codePoint(at: offset).end).scalar
  }

  /// The code point two after the next input code point.
  func peekThird() -> Unicode.Scalar? {
    let second = codePoint(at: offset).end
    return codePoint(at: codePoint(at: second).end).scalar
  }

  /// The next byte of the input, or `nil` at its end. Unlike ``peek()`` this
  /// does no decoding and no preprocessing.
  func peekByte() -> UInt8? {
    offset < bytes.count ? bytes[offset] : nil
  }

  /// Consumes bytes for as long as `isIncluded` accepts them: the fast path
  /// over a run of input that needs no decoding and no preprocessing.
  ///
  /// `isIncluded` must refuse the bytes that preprocessing changes (0x00,
  /// 0x0C, and 0x0D), and must refuse bytes of 0x80 and above unless every
  /// code point is acceptable where it is used.
  mutating func consumeBytes(while isIncluded: (UInt8) -> Bool) {
    var index = offset
    while index < bytes.count, isIncluded(bytes[index]) {
      index += 1
    }
    offset = index
  }

  /// The original text between two offsets, without preprocessing.
  func text(in range: Range<Int>) -> String {
    String(unsafeUninitializedCapacity: range.count) { buffer in
      buffer.initialize(fromContentsOf: bytes[range])
    }
  }

  /// Consumes the next input code point and returns it.
  @discardableResult
  mutating func consume() -> Unicode.Scalar? {
    let (scalar, end) = codePoint(at: offset)
    offset = end
    return scalar
  }
}
