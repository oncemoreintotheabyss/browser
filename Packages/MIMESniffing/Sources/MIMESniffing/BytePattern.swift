/// A byte pattern and its mask, matched by the MIME Sniffing standard's
/// "pattern matching algorithm"
/// (https://mimesniff.spec.whatwg.org/#pattern-matching-algorithm).
struct BytePattern: Sendable {
  let pattern: [UInt8]
  /// 0xFF: the byte must match; 0xDF: it matches ignoring ASCII case; 0x00: any byte.
  let mask: [UInt8]
  /// Leading bytes skipped before matching: whitespace bytes for the scriptable rows of the
  /// unknown type table, none for every other row.
  let ignored: Set<UInt8>

  init(pattern: [UInt8], mask: [UInt8], ignored: Set<UInt8> = []) {
    precondition(pattern.count == mask.count, "a pattern and its mask have the same length")
    self.pattern = pattern
    self.mask = mask
    self.ignored = ignored
  }

  /// A pattern every byte of which must match exactly.
  init(exactly pattern: [UInt8]) {
    self.init(pattern: pattern, mask: Array(repeating: 0xFF, count: pattern.count))
  }

  func matches(_ input: [UInt8]) -> Bool {
    guard input.count >= pattern.count else { return false }
    var start = 0
    while start < input.count, ignored.contains(input[start]) {
      start += 1
    }
    // The standard does not say what happens when skipping leaves too few
    // bytes; it can only mean no match.
    guard input.count - start >= pattern.count else { return false }
    for (offset, expected) in pattern.enumerated()
    where input[start + offset] & mask[offset] != expected {
      return false
    }
    return true
  }
}
