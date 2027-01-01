/// Text after white space processing, and where in the text node's own text
/// each of its UTF-16 code units came from, so that a place in what is laid
/// out can be named as a place in the DOM.
struct SourcedText: Sendable {
  private(set) var scalars = String.UnicodeScalarView()

  /// For each UTF-16 code unit of `text`, its UTF-16 offset in the source.
  /// A space that stands for several collapsed ones comes from the first.
  private(set) var sources: [Int] = []

  /// The UTF-16 length of the source.
  var end = 0

  var text: String { String(scalars) }

  var isEmpty: Bool { scalars.isEmpty }

  var last: Unicode.Scalar? { scalars.last }

  /// For each UTF-16 offset in `text`, its end included, the offset in the
  /// source: a code unit's own source, and for the end, the source's end.
  /// The offset after a kept space is so the offset of the next kept
  /// character, past the spaces that collapsed into it.
  var boundaries: [Int] { sources + [end] }

  mutating func append(_ scalar: Unicode.Scalar, from source: Int) {
    scalars.append(scalar)
    for unit in 0..<scalar.utf16.count {
      sources.append(source + unit)
    }
  }

  /// The text with each character replaced by what `transform` makes of it, given its index in
  /// `scalars`. What a character becomes comes from where that character came from: both S's that
  /// a capital ß is written with come from the ß.
  func mapped(_ transform: (Unicode.Scalar, Int) -> String) -> SourcedText {
    var result = SourcedText()
    result.end = end
    var unit = 0
    for (index, scalar) in scalars.enumerated() {
      let origins = sources[unit..<(unit + scalar.utf16.count)]
      for (offset, replacement) in transform(scalar, index).unicodeScalars.enumerated() {
        result.scalars.append(replacement)
        for replacementUnit in 0..<replacement.utf16.count {
          let origin = offset == 0 ? min(replacementUnit, origins.count - 1) : origins.count - 1
          result.sources.append(origins[origins.startIndex + origin])
        }
      }
      unit += scalar.utf16.count
    }
    return result
  }

  mutating func removeLast() {
    guard let scalar = scalars.popLast() else { return }
    sources.removeLast(scalar.utf16.count)
  }

  /// Removes the spaces at the start.
  mutating func dropLeadingSpaces() {
    while let first = scalars.first, first == WhiteSpace.space {
      scalars.removeFirst()
      sources.removeFirst()
    }
  }
}
