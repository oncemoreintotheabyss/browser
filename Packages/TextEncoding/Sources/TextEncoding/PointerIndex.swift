/// The reverse of a `CodePointIndex`, for encoders: each code point's first
/// pointer.
///
/// https://encoding.spec.whatwg.org/#index-pointer
struct PointerIndex: Sendable {
  private let pointers: [UInt32: Int]

  init(_ index: CodePointIndex) {
    var pointers: [UInt32: Int] = [:]
    for (pointer, codePoint) in index.codePoints.enumerated()
    where codePoint != CodePointIndex.unmapped && pointers[codePoint] == nil {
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
}
