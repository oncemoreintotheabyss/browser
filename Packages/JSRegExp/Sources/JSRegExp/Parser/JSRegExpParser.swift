/// A recursive descent parser for the Pattern grammar (ECMA-262 22.2.1), with Annex B.1.2's
/// grammar for patterns without `u` or `v`.
///
/// The goal symbol's parameters come from the flags and from a scan of the pattern made before
/// parsing (`CaptureScan`): [UnicodeMode] for `u` or `v`, [UnicodeSetsMode] for `v`, and
/// [NamedCaptureGroups] for `u`, `v`, or a pattern with a group name (B.1.2.9 ParsePattern).
struct JSRegExpParser {
  /// The pattern's characters: code units without `u` or `v`, code points with either.
  let characters: [UInt32]

  /// [UnicodeMode]: `u` or `v`.
  let isUnicodeMode: Bool

  /// [UnicodeSetsMode]: `v`.
  let isUnicodeSetsMode: Bool

  /// [NamedCaptureGroups]: `\k` is a backreference and not an identity escape.
  let hasNamedCaptureGroups: Bool

  /// CountLeftCapturingParensWithin the whole pattern, which a DecimalEscape is checked against
  /// before the groups after it have been parsed.
  let totalCaptureCount: Int

  /// The index of the next character to read.
  var position = 0

  /// The capturing groups opened so far.
  var captureCount = 0

  /// The named groups so far, for the early errors on duplicate names.
  var namedGroups = NamedGroupTable()

  /// The alternatives that contain the current position, outermost first.
  var place: [NamedGroupTable.Step] = []

  /// The disjunctions opened so far, to number them.
  var disjunctionCount = 0

  /// The names used by `\k` and where, checked once every group is known.
  var namedBackreferences: [(name: String, offset: Int)] = []

  init(characters: [UInt32], flags: JSRegExpFlags, scan: CaptureScan) {
    self.characters = characters
    isUnicodeMode = flags.isUnicodeMode
    isUnicodeSetsMode = flags.contains(.unicodeSets)
    hasNamedCaptureGroups = flags.isUnicodeMode || scan.hasGroupName
    totalCaptureCount = scan.captureCount
  }

  /// Pattern: a Disjunction that takes the whole text, and the early errors that need all of it.
  mutating func parsePattern() throws(JSRegExpSyntaxError) -> JSRegExpNode {
    let root = try parseDisjunction()
    if position < characters.count {
      throw error(next(is: ")") ? "Unmatched ')'" : "Unexpected character")
    }
    for reference in namedBackreferences where !namedGroups.contains(reference.name) {
      throw JSRegExpSyntaxError(
        message: "No group named '\(reference.name)'", offset: reference.offset)
    }
    return root
  }

  // MARK: Reading characters

  /// The character `offset` places ahead, if there is one.
  func peek(_ offset: Int = 0) -> UInt32? {
    let index = position + offset
    return index < characters.count ? characters[index] : nil
  }

  /// The character `offset` places ahead if it is ASCII, for switching over syntax characters.
  func peekASCII(_ offset: Int = 0) -> Unicode.Scalar? {
    guard let character = peek(offset), character < 0x80 else { return nil }
    return Unicode.Scalar(UInt8(character))
  }

  /// Whether the character `offset` places ahead is `scalar`.
  func next(is scalar: Unicode.Scalar, offset: Int = 0) -> Bool {
    peek(offset) == scalar.value
  }

  /// Whether the next characters spell `text`, which is ASCII.
  func next(spells text: String) -> Bool {
    text.unicodeScalars.enumerated().allSatisfy { offset, scalar in next(is: scalar, offset: offset)
    }
  }

  /// Reads `scalar` if it is next.
  mutating func consume(_ scalar: Unicode.Scalar) -> Bool {
    guard next(is: scalar) else { return false }
    position += 1
    return true
  }

  /// Reads `text`, which is ASCII, if it is next.
  mutating func consume(spelling text: String) -> Bool {
    guard next(spells: text) else { return false }
    position += text.unicodeScalars.count
    return true
  }

  /// Reads the next character. There must be one.
  mutating func advance() -> UInt32 {
    defer { position += 1 }
    return characters[position]
  }

  /// A syntax error at the current position, or at `offset`.
  func error(_ message: String, at offset: Int? = nil) -> JSRegExpSyntaxError {
    JSRegExpSyntaxError(message: message, offset: offset ?? position)
  }
}
