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
