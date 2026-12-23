import CSSParser
import StyleOutput

/// A declared value that matched its property's grammar, before it is
/// computed for an element.
///
/// Each property's parser produces only the cases its grammar allows, and
/// its computation reads only those, so the pairing is checked once, at
/// parse time. Keywords are kept as the CSS keyword in lowercase.
public enum SpecifiedValue: Sendable, Hashable {
  /// A background layer property: one value per layer, the top one first.
  case backgroundLayers([BackgroundLayerValue])
  case color(StyleColor)
  case colorScheme(ColorSchemeValue)
  /// `contain` other than `none`, with `strict` and `content` spelled out.
  case contain(Containment)
  case content(GeneratedContent)
  /// `counter-reset`, `counter-increment`, or `counter-set`: the counters
  /// named, in order; empty for `none`.
  case counterChanges([CounterChange])
  case display(Display)
  case fontFamily([FontFamily])
  case fontSize(FontSize)
  case fontStyle(FontStyle)
  case fontWeight(FontWeight)
  /// A grid placement: `auto`, a line, or a span.
  case gridLine(GridLine)
  /// A track list, `repeat()` expanded; empty for `none`.
  case gridTracks([SpecifiedTrackSize])
  case integer(Int)
  case keyword(String)
  case length(SpecifiedLength)
  /// Two lengths, horizontal then vertical: an elliptical corner's radii.
  case lengthPair(SpecifiedLength, SpecifiedLength)
  case listStyleType(ListStyleType)
  case number(Double)
  /// `scale`: as computed, since it depends on nothing but itself.
  case scale(Scale)
  /// `box-shadow` or `text-shadow`: the shadows, the first on top; empty
  /// for `none`.
  case shadows([SpecifiedShadow])
  /// `text-decoration-line` other than `none`.
  case textDecorationLine(TextDecorationLine)
  /// A list of times in seconds: `transition-delay` and the other timing
  /// properties.
  case times([Double])
  /// The value of a custom property: its component values as written,
  /// without white space at either end (CSS Variables 1, section 2).
  case tokens([CSSComponentValue])
  /// `transform`: its functions in order; empty for `none`.
  case transform([SpecifiedTransformFunction])

  /// `font-size`: CSS Fonts 4, section 2.5.
  public enum FontSize: Sendable, Hashable {
    /// `xx-small` through `xxx-large`.
    case absolute(String)
    case larger
    case length(SpecifiedLength)
    case smaller
  }

  /// `font-weight`: CSS Fonts 4, section 2.2.
  public enum FontWeight: Sendable, Hashable {
    case bolder
    case lighter
    case number(Double)
  }
}

/// One counter of `counter-reset`, `counter-increment`, or `counter-set`
/// (CSS Lists 3, sections 4.1 and 4.2) and its integer.
public struct CounterChange: Sendable, Hashable {
  public var name: String
  /// The integer written; nil when left out, which is 0 for a reset and a
  /// set, 1 for an increment, and "computed from the list" for a reversed
  /// reset.
  public var value: Int?
  /// Whether `counter-reset` names it as `reversed(name)`.
  public var isReversed: Bool

  public init(name: String, value: Int?, isReversed: Bool = false) {
    self.name = name
    self.value = value
    self.isReversed = isReversed
  }
}

/// The value of `content`: CSS Generated Content 3, section 1.
public enum GeneratedContent: Sendable, Hashable {
  case none
  case normal
  case items([Item])

  /// One part of the generated text.
  public enum Item: Sendable, Hashable {
    /// `attr(name)`: the element's attribute, or nothing.
    case attribute(String)
    case closeQuote
    /// `counter(name, style)`: the innermost counter of that name.
    case counter(name: String, style: String)
    /// `counters(name, separator, style)`: every counter of that name,
    /// outermost first.
    case counters(name: String, separator: String, style: String)
    case noCloseQuote
    case noOpenQuote
    case openQuote
    case string(String)
  }
}
