import Infra

/// The tokenizer's input stream: the code points of the document after newline normalization
/// (https://html.spec.whatwg.org/multipage/parsing.html#preprocessing-the-input-stream).
struct InputStream: Sendable {
  /// The input with every CR LF pair and every lone CR replaced by LF.
  let scalars: ContiguousArray<Unicode.Scalar>

  /// How many code points have been consumed. The end of the input counts as one more code
  /// point, so that it can be consumed and reconsumed like any other.
  private(set) var position = 0

  // `location(of:)` is asked about offsets that almost always grow, so it remembers where it
  // got to and only walks the input once.
  private var locatedOffset = 0
  private var locatedLine = 1
  private var locatedColumn = 1

  /// The offsets of the code points that were lone surrogates in UTF-16 input. Each is U+FFFD
  /// in `scalars`, since a `Unicode.Scalar` cannot be a surrogate.
  let surrogateOffsets: Set<Int>

  init(_ text: String) {
    var normalizer = NewlineNormalizer(capacity: text.utf8.count)
    for scalar in text.unicodeScalars {
      normalizer.append(scalar)
    }
    scalars = normalizer.scalars
    surrogateOffsets = []
  }

  /// The input stream of UTF-16 code units, which may hold lone surrogates, as a script's
  /// string can.
  init(utf16 units: some Collection<UInt16>) {
    var normalizer = NewlineNormalizer(capacity: units.count)
    var surrogateOffsets = Set<Int>()
    var remaining = units[...]
    while let unit = remaining.popFirst() {
      if UTF16.isLeadSurrogate(unit), let next = remaining.first, UTF16.isTrailSurrogate(next) {
        remaining.removeFirst()
        normalizer.append(UTF16.decode(UTF16.EncodedScalar([unit, next])))
      } else if let scalar = Unicode.Scalar(unit) {
        normalizer.append(scalar)
      } else {
        surrogateOffsets.insert(normalizer.scalars.count)
        normalizer.append(.replacementCharacter)
      }
    }
    scalars = normalizer.scalars
    self.surrogateOffsets = surrogateOffsets
  }

  /// The offset of the current input character: the last one consumed.
  var currentOffset: Int { position - 1 }

  /// Consumes the next input character. `nil` is the end of the input.
  mutating func consume() -> Unicode.Scalar? {
    let scalar = peek()
    position += 1
    return scalar
  }

  /// Makes the current input character the next one to be consumed.
  mutating func reconsume() {
    position -= 1
  }

  /// Consumes `count` code points that have already been looked at with `peek`.
  mutating func skip(_ count: Int) {
    position += count
  }

  /// The code point `offset` places after the next input character, without consuming it.
  func peek(_ offset: Int = 0) -> Unicode.Scalar? {
    let index = position + offset
    return index < scalars.count ? scalars[index] : nil
  }

  /// Whether the next input characters are `text`, which must be ASCII. With
  /// `ignoringASCIICase`, `text` must be lowercase.
  func isNext(_ text: StaticString, ignoringASCIICase: Bool = false) -> Bool {
    text.withUTF8Buffer { bytes in
      guard position + bytes.count <= scalars.count else { return false }
      for (offset, byte) in bytes.enumerated() {
        let scalar = scalars[position + offset]
        let candidate = ignoringASCIICase ? scalar.asciiLowercased : scalar
        if candidate.value != UInt32(byte) { return false }
      }
      return true
    }
  }

  /// The one-based line and column of the code point at `offset`. Columns count UTF-16 code
  /// units, as html5lib-tests and JavaScript-facing tools do.
  mutating func location(of offset: Int) -> (line: Int, column: Int) {
    if offset < locatedOffset {
      locatedOffset = 0
      locatedLine = 1
      locatedColumn = 1
    }
    while locatedOffset < offset {
      let scalar = scalars[locatedOffset]
      if scalar == "\n" {
        locatedLine += 1
        locatedColumn = 1
      } else {
        locatedColumn += UTF16.width(scalar)
      }
      locatedOffset += 1
    }
    return (locatedLine, locatedColumn)
  }
}
