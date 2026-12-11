/// Index gb18030 ranges, which covers the four-byte sequences of gb18030.
///
/// Unlike the other indexes it lists only where each run of consecutive code
/// points starts; the table is generated, in `Generated/`.
///
/// https://encoding.spec.whatwg.org/#index-gb18030-ranges
enum GB18030Ranges {
  /// The index gb18030 ranges code point for `pointer`, or `nil` when there is none.
  ///
  /// https://encoding.spec.whatwg.org/#index-gb18030-ranges-code-point
  static func scalar(pointer: Int) -> Unicode.Scalar? {
    if (pointer > 39419 && pointer < 189000) || pointer > 1_237_575 { return nil }
    if pointer == 7457 { return "\u{E7C7}" }
    guard let range = ranges.last(where: { $0.pointer <= pointer }) else { return nil }
    return Unicode.Scalar(range.codePoint + UInt32(pointer - range.pointer))
  }

  /// The index gb18030 ranges pointer for `scalar`, which is not ASCII.
  ///
  /// https://encoding.spec.whatwg.org/#index-gb18030-ranges-pointer
  static func pointer(for scalar: Unicode.Scalar) -> Int {
    if scalar == "\u{E7C7}" { return 7457 }
    // The first range starts at U+0080, so every scalar value that is not
    // ASCII has one.
    let range = ranges.last { $0.codePoint <= scalar.value } ?? ranges[0]
    return range.pointer + Int(scalar.value - range.codePoint)
  }
}
