/// The computed value of `text-align-last`: how the last line of a block, and
/// a line before a forced break, is aligned. Each raw value is the CSS keyword,
/// which is also the JSON form.
///
/// [CSS Text 3, section 6.3](https://drafts.csswg.org/css-text-3/#text-align-last-property)
///
/// `match-parent` is not a case: Style resolves it.
public enum TextAlignLast: String, Sendable, Hashable, Codable, CaseIterable {
  /// As `text-align` says, or at the start when that is `justify`.
  case auto

  case center
  case end
  case justify
  case left
  case right
  case start

  /// How the line is aligned under a `text-align` of `textAlign`.
  public func resolved(textAlign: TextAlign) -> TextAlign {
    switch self {
    case .auto: textAlign == .justify ? .start : textAlign
    case .center: .center
    case .end: .end
    case .justify: .justify
    case .left: .left
    case .right: .right
    case .start: .start
    }
  }
}
