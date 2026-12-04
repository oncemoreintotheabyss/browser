import CSSParser
import StyleOutput

/// A declared value that matched its property's grammar, before it is
/// computed for an element.
///
/// Each property's parser produces only the cases its grammar allows, and
/// its computation reads only those, so the pairing is checked once, at
/// parse time. Keywords are kept as the CSS keyword in lowercase.
public enum SpecifiedValue: Sendable, Hashable {
  case color(StyleColor)
  case content(GeneratedContent)
  case display(Display)
  case fontFamily([FontFamily])
  case fontSize(FontSize)
  case fontStyle(FontStyle)
  case fontWeight(FontWeight)
  case integer(Int)
  case keyword(String)
  case length(SpecifiedLength)
  case listStyleType(ListStyleType)
  case number(Double)
  /// The value of a custom property: its component values as written,
  /// without white space at either end (CSS Variables 1, section 2).
  case tokens([CSSComponentValue])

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
    case noCloseQuote
    case noOpenQuote
    case openQuote
    case string(String)
  }
}
