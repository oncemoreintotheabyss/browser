/// The reverse of a `CodePointIndex`, for encoders: each code point's first
/// pointer.
///
/// https://encoding.spec.whatwg.org/#index-pointer
struct PointerIndex: Sendable {
  private let pointers: [UInt32: Int]

  /// - Parameters:
  ///   - index: The index to reverse.
  ///   - excluded: Pointers to leave out, as if the index did not have them.
  ///   - preferringLast: Code points that get their last pointer instead.
  init(
    _ index: CodePointIndex,
    excluding excluded: ClosedRange<Int>? = nil,
    preferringLast: Set<UInt32> = []
  ) {
    var pointers: [UInt32: Int] = [:]
    for (pointer, codePoint) in index.codePoints.enumerated()
    where codePoint != CodePointIndex.unmapped && excluded?.contains(pointer) != true
      && (pointers[codePoint] == nil || preferringLast.contains(codePoint))
    {
      pointers[codePoint] = pointer
    }
    self.pointers = pointers
  }

  /// The index pointer for `scalar`: the first pointer whose code point it
  /// is, or `nil` when the index has none.
  func pointer(for scalar: Unicode.Scalar) -> Int? {
    pointers[scalar.value]
  }

  /// Index Big5 without the Hong Kong Supplementary Character Set extensions
  /// (pointers below (0xA1 - 0x81) × 157), reversed, with the last pointer for
  /// six box-drawing and CJK characters: the "index Big5 pointer".
  ///
  /// https://encoding.spec.whatwg.org/#index-big5-pointer
  static let big5 = PointerIndex(
    .big5,
    excluding: 0...((0xA1 - 0x81) * 157 - 1),
    preferringLast: [0x2550, 0x255E, 0x2561, 0x256A, 0x5341, 0x5345]
  )

  /// Index EUC-KR, reversed.
  static let eucKR = PointerIndex(.eucKR)

  /// Index gb18030, reversed.
  static let gb18030 = PointerIndex(.gb18030)

  /// Index jis0208, reversed.
  static let jis0208 = PointerIndex(.jis0208)

  /// Index jis0208 without the NEC selected IBM extensions (pointers 8272 to
  /// 8835), reversed: the "index Shift_JIS pointer".
  ///
  /// https://encoding.spec.whatwg.org/#index-shift_jis-pointer
  static let shiftJIS = PointerIndex(.jis0208, excluding: 8272...8835)
}
