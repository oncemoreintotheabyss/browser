/// The reverse of a `CodePointIndex`, for encoders: each code point's first
/// pointer.
///
/// https://encoding.spec.whatwg.org/#index-pointer
struct PointerIndex: Sendable {
  private let pointers: [UInt32: Int]

  /// - Parameters:
  ///   - index: The index to reverse.
  ///   - excluded: Pointers to leave out, as if the index did not have them.
  init(_ index: CodePointIndex, excluding excluded: ClosedRange<Int>? = nil) {
    var pointers: [UInt32: Int] = [:]
    for (pointer, codePoint) in index.codePoints.enumerated()
    where codePoint != CodePointIndex.unmapped && pointers[codePoint] == nil
      && excluded?.contains(pointer) != true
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

  /// Index EUC-KR, reversed.
  static let eucKR = PointerIndex(.eucKR)

  /// Index jis0208, reversed.
  static let jis0208 = PointerIndex(.jis0208)

  /// Index jis0208 without the NEC selected IBM extensions (pointers 8272 to
  /// 8835), reversed: the "index Shift_JIS pointer".
  ///
  /// https://encoding.spec.whatwg.org/#index-shift_jis-pointer
  static let shiftJIS = PointerIndex(.jis0208, excluding: 8272...8835)
}
