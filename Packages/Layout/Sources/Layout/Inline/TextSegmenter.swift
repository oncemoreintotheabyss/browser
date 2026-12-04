import StyleOutput

/// Cuts the text of one text node, after phase I, into items: segments
/// between soft wrap opportunities, preserved tabs, and forced breaks.
///
/// [CSS Text 3, section 5](https://drafts.csswg.org/css-text-3/#line-breaking):
/// "In most writing systems, in the absence of hyphenation a soft wrap
/// opportunity occurs only at word boundaries. Many such systems [...] use
/// spaces or punctuation to explicitly separate words". Here the
/// opportunities are after spaces and after U+200B ZERO WIDTH SPACE, which
/// covers text in languages that separate words with spaces. Breaking after
/// punctuation and inside words of scripts without spaces needs the Unicode
/// line breaking algorithm (UAX #14), which the Typesetting package has.
///
/// Where the opportunity is after spaces depends on `white-space`
/// (section 4.1.1): "for pre-wrap, a soft wrap opportunity exists at the end
/// of a sequence of spaces and/or tabs, while for break-spaces, a soft wrap
/// opportunity exists after every space and every tab." With `nowrap` there
/// are none.
struct TextSegmenter {
  let measurer: StyledTextMeasurer
  let node: StyledNodeID
  let style: ComputedStyle

  /// The items of `text`, which phase I has processed.
  func items(of text: String) -> [InlineItem] {
    let characters = Array(text.unicodeScalars)
    let wraps = style.textWrapMode == .wrap
    var items: [InlineItem] = []
    var current = String.UnicodeScalarView()
    for (offset, character) in characters.enumerated() {
      let next = offset + 1 < characters.count ? characters[offset + 1] : nil
      switch character {
      case WhiteSpace.lineFeed:
        appendSegment(&current, breaksAfter: false, to: &items)
        items.append(.forcedBreak)
      case WhiteSpace.tab:
        appendSegment(&current, breaksAfter: false, to: &items)
        let breaksAfter = wraps && opportunityFollowsSpace(before: next)
        items.append(.tab(PreservedTab(node: node, style: style, breaksAfter: breaksAfter)))
      default:
        current.append(character)
        if wraps, opportunity(after: character, before: next) {
          appendSegment(&current, breaksAfter: true, to: &items)
        }
      }
    }
    appendSegment(&current, breaksAfter: false, to: &items)
    return items
  }

  /// Whether there is a soft wrap opportunity between two characters.
  private func opportunity(after character: Unicode.Scalar, before next: Unicode.Scalar?) -> Bool {
    if character == WhiteSpace.zeroWidthSpace { return true }
    guard character == WhiteSpace.space else { return false }
    return opportunityFollowsSpace(before: next)
  }

  /// Whether there is a soft wrap opportunity after a space or tab that the
  /// character `next` follows.
  private func opportunityFollowsSpace(before next: Unicode.Scalar?) -> Bool {
    if style.whiteSpaceCollapse == .breakSpaces { return true }
    guard let next else { return true }
    return next != WhiteSpace.space && next != WhiteSpace.tab
  }

  private func appendSegment(
    _ current: inout String.UnicodeScalarView,
    breaksAfter: Bool,
    to items: inout [InlineItem]
  ) {
    guard !current.isEmpty else { return }
    items.append(.text(segment(String(current), breaksAfter: breaksAfter)))
    current = String.UnicodeScalarView()
  }

  /// A measured segment.
  ///
  /// Which spaces at its end are special at the end of a line is phase II
  /// (section 4.1.2): collapsible spaces are removed; preserved spaces that
  /// may wrap (`pre-wrap`) hang; under `pre` and `break-spaces` they are
  /// like any other character.
  func segment(_ text: String, breaksAfter: Bool) -> TextSegment {
    let width = measurer.width(of: text, in: style)
    let collapses = WhiteSpace.collapsesSpaces(style.whiteSpaceCollapse)
    let hangs =
      !collapses && style.whiteSpaceCollapse != .breakSpaces && style.textWrapMode == .wrap
    var trailingSpaceWidth = 0.0
    if collapses || hangs {
      let trimmed = Self.removingTrailingSpaces(text)
      if trimmed.unicodeScalars.count != text.unicodeScalars.count {
        trailingSpaceWidth = width - measurer.width(of: trimmed, in: style)
      }
    }
    return TextSegment(
      node: node,
      style: style,
      text: text,
      width: width,
      trailingSpaceWidth: trailingSpaceWidth,
      trailingSpacesHang: hangs,
      breaksAfter: breaksAfter
    )
  }

  static func removingTrailingSpaces(_ text: String) -> String {
    var scalars = text.unicodeScalars
    while scalars.last == WhiteSpace.space {
      scalars.removeLast()
    }
    return String(scalars)
  }

  static func removingLeadingSpaces(_ text: String) -> String {
    String(text.unicodeScalars.drop { $0 == WhiteSpace.space })
  }
}
