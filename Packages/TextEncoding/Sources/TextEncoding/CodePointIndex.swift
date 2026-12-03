/// An index of a legacy multi-byte encoding: an ordered list of pointers and
/// their code points. The indexes themselves are generated, in `Generated/`.
///
/// https://encoding.spec.whatwg.org/#index
struct CodePointIndex: Sendable {
  /// Stands for "no code point" in `codePoints`. U+FFFF is a noncharacter that
  /// no index maps to.
  static let unmapped: UInt32 = 0xFFFF

  /// The code point of each pointer, from pointer 0 to the last one the index has.
  let codePoints: [UInt32]

  /// Creates an index from the parts its table is generated in.
  init(parts: [[UInt32]]) {
    codePoints = Array(parts.joined())
  }

  /// The index code point for `pointer`, or `nil` when the index has none.
  ///
  /// https://encoding.spec.whatwg.org/#index-code-point
  func scalar(pointer: Int) -> Unicode.Scalar? {
    guard codePoints.indices.contains(pointer) else { return nil }
    let codePoint = codePoints[pointer]
    guard codePoint != CodePointIndex.unmapped else { return nil }
    return Unicode.Scalar(codePoint)
  }
}
