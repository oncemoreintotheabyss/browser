/// Where a selection made with the pointer started, and by what unit it
/// grows: a character for a click, a word for a double-click, a paragraph
/// for a triple-click.
struct SelectionAnchor: Sendable, Hashable {
  enum Granularity: Sendable, Hashable {
    case character
    case word
    case paragraph

    /// The unit a click selects by: one click a character, two a word,
    /// three or more a paragraph.
    init(clickCount: Int) {
      switch clickCount {
      case ...1: self = .character
      case 2: self = .word
      default: self = .paragraph
      }
    }
  }

  /// The unit the selection started in: the character position clicked, or
  /// the word or paragraph around it.
  let unit: ClosedRange<TextPosition>

  let granularity: Granularity

  /// The anchor and focus of a selection from this anchor to the unit
  /// `other`: the whole of both, whichever comes first, as browsers extend
  /// a selection made by words or paragraphs.
  func extended(to other: ClosedRange<TextPosition>) -> (anchor: TextPosition, focus: TextPosition)
  {
    if other.lowerBound < unit.lowerBound {
      return (unit.upperBound, other.lowerBound)
    }
    return (unit.lowerBound, other.upperBound)
  }
}
