import StyleOutput

/// Phase I of white space processing, across one inline formatting context.
///
/// [CSS Text 3, section 4.1.1](https://drafts.csswg.org/css-text-3/#white-space-phase-1):
/// "If white-space is set to normal, nowrap, or pre-line, white space
/// characters are considered collapsible and are processed by performing the
/// following steps:
///
/// 1. Any sequence of collapsible spaces and tabs immediately preceding or
///    following a segment break is removed.
/// 2. Collapsible segment breaks are transformed for rendering according to
///    the segment break transformation rules.
/// 3. Every collapsible tab is converted to a collapsible space (U+0020).
/// 4. Any collapsible space immediately following another collapsible
///    space— even one outside the boundary of the inline containing that
///    space, provided both spaces are within the same inline formatting
///    context— is collapsed to have zero advance width."
///
/// A collapsed space is removed here, not kept at zero width: the space
/// before it holds the same soft wrap opportunity.
///
/// Segment breaks that collapse become spaces, which the transformation rules
/// (section 4.1.3) leave to the browser; not removing them between East Asian
/// characters is a known gap. Step 1 matters for `pre-line`, whose segment
/// breaks are preserved: spaces before one are removed from the text node
/// they are in, and spaces after one are removed like a space after a
/// space, across text nodes too.
struct WhiteSpaceCollapsing {
  /// Whether the last character kept was a collapsible space, or a
  /// preserved segment break among collapsible spaces: either way a
  /// collapsible space next is removed.
  private(set) var followsCollapsibleSpace = false

  /// The text of one text node after phase I. Preserved segment breaks are
  /// line feeds; preserved tabs are tabs; every other white space character
  /// that is kept is a space. The result says where each of its UTF-16 code
  /// units came from in `text` (see ``SourcedText``).
  mutating func process(_ text: String, collapse: WhiteSpaceCollapse) -> SourcedText {
    let collapses = WhiteSpace.collapsesSpaces(collapse)
    let preservesBreaks = WhiteSpace.preservesBreaks(collapse)
    var result = SourcedText()
    var source = 0
    for character in text.unicodeScalars {
      defer { source += character.utf16.count }
      if character == WhiteSpace.lineFeed, preservesBreaks {
        // Step 1: collapsible spaces on either side of a segment break go.
        while collapses, result.last == WhiteSpace.space {
          result.removeLast()
        }
        result.append(WhiteSpace.lineFeed, from: source)
        followsCollapsibleSpace = collapses
      } else if !WhiteSpace.isWhiteSpace(character) {
        result.append(character, from: source)
        followsCollapsibleSpace = false
      } else if collapses {
        if !followsCollapsibleSpace {
          result.append(WhiteSpace.space, from: source)
        }
        followsCollapsibleSpace = true
      } else {
        let kept = character == WhiteSpace.tab ? WhiteSpace.tab : WhiteSpace.space
        result.append(kept, from: source)
      }
    }
    result.end = source
    return result
  }

  /// Records content that is not text, such as an atomic inline, between two
  /// runs of text: a space after it does not follow a space.
  mutating func passContent() {
    followsCollapsibleSpace = false
  }
}
