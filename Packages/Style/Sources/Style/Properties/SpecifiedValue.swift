import CSSParser
import StyleOutput

/// A declared value that matched its property's grammar, before it is
/// computed for an element.
///
/// Each property's parser produces only the cases its grammar allows, and
/// its computation reads only those, so the pairing is checked once, at
/// parse time. Keywords are kept as the CSS keyword in lowercase.
public enum SpecifiedValue: Sendable, Hashable {
  /// `aspect-ratio`: as computed, since it depends on nothing but itself.
  case aspectRatio(AspectRatio)
  /// A background layer property: one value per layer, the top one first.
  case backgroundLayers([BackgroundLayerValue])
  case color(StyleColor)
  case colorScheme(ColorSchemeValue)
  /// `contain` other than `none`, with `strict` and `content` spelled out.
  case contain(Containment)
  case content(GeneratedContent)
  /// `counter-reset`, `counter-increment`, or `counter-set`: the counters
  /// named, in order; empty for `none`. A value left out is nil.
  case counterChanges([CounterChange])
  /// A `<custom-ident>` or `<dashed-ident>`, case-sensitive, as written.
  case customIdent(String)
  case display(Display)
  /// `animation-timing-function` or `transition-timing-function`: one per
  /// animation or transition.
  case easingFunctions([EasingFunction])
  case fontFamily([FontFamily])
  /// `font-feature-settings`: empty for `normal`.
  case fontFeatureSettings([FontFeatureSetting])
  case fontSize(FontSize)
  case fontStyle(FontStyle)
  case fontWeight(FontWeight)
  /// `hyphenate-limit-chars`, its values left out filled in.
  case hyphenationCharacterLimits(HyphenationCharacterLimits)
  /// A grid placement: `auto`, a line, or a span.
  case gridLine(GridLine)
  /// `grid-template-areas`, its rows checked: no rows for `none`.
  case gridTemplateAreas(GridTemplateAreas)
  /// `grid-template-columns` or `grid-template-rows`: its line names, sizes, and `repeat()`s
  /// as written; empty for `none`.
  case gridTrackList([SpecifiedTrackListComponent])
  /// `grid-auto-columns` or `grid-auto-rows`: the sizes in order.
  case gridTracks([SpecifiedTrackSize])
  /// `initial-letter`, `drop` and `raise` already a sink.
  case initialLetter(InitialLetter)
  case integer(Int)
  case keyword(String)
  /// Several keywords, each once, in the order the grammar lists them: a value of
  /// `font-variant-numeric` and the other longhands whose value is a set of keywords.
  case keywords([String])
  case length(SpecifiedLength)
  /// Two lengths, horizontal then vertical: an elliptical corner's radii.
  case lengthPair(SpecifiedLength, SpecifiedLength)
  /// A list of values: one per item of a comma-separated list, or the
  /// parts of one item, for the uncarried properties whose values are
  /// lists.
  case list([SpecifiedValue])
  case listStyleType(ListStyleType)
  /// The value of an uncarried property with no typed form here: its
  /// component values as written, once they match its grammar.
  case matched([CSSComponentValue])
  /// `math-depth: add(<integer>)`: the parent's depth plus the integer.
  case mathDepthAddition(Int)
  case number(Double)
  /// `scale`: as computed, since it depends on nothing but itself.
  case scale(Scale)
  /// `box-shadow` or `text-shadow`: the shadows, the first on top; empty
  /// for `none`.
  case shadows([SpecifiedShadow])
  /// `text-decoration-line` other than `none`.
  case textDecorationLine(TextDecorationLine)
  case textOverflow(TextOverflow)
  /// A list of times in seconds: `transition-delay` and the other timing
  /// properties.
  case times([Double])
  /// The value of a custom property: its component values as written,
  /// without white space at either end (CSS Variables 1, section 2).
  case tokens([CSSComponentValue])
  /// `transform`: its functions in order; empty for `none`.
  case transform([SpecifiedTransformFunction])
  /// `white-space-trim` other than `none`.
  case whiteSpaceTrim(WhiteSpaceTrim)

  /// `font-size`: CSS Fonts 4, section 2.5.
  public enum FontSize: Sendable, Hashable {
    /// `xx-small` through `xxx-large`.
    case absolute(String)
    case larger
    case length(SpecifiedLength)
    /// The parent's size, scaled by the change in `math-depth` (MathML Core).
    case math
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
  /// The list, and the alternative text after `/`, for speech: kept for
  /// `getComputedStyle()`, not rendered.
  case items([Item], alternativeText: [String])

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
