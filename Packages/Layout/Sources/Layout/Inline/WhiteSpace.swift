import StyleOutput
import Typesetting

/// The characters white space processing acts on, and what each value of
/// `white-space-collapse` does with them.
///
/// [CSS Text 3, section 4.1](https://drafts.csswg.org/css-text-3/#white-space-rules):
/// "white space processing in CSS affects only the document white space
/// characters: spaces (U+0020), tabs (U+0009), and segment breaks", and
/// "Carriage returns (U+000D) are treated identically to spaces (U+0020) in
/// all respects." A segment break is a line feed: HTML has normalized line
/// endings before CSS sees the text.
enum WhiteSpace {
  static let space: Unicode.Scalar = " "
  static let tab: Unicode.Scalar = "\t"
  static let lineFeed: Unicode.Scalar = "\n"
  static let carriageReturn: Unicode.Scalar = "\r"
  static let zeroWidthSpace: Unicode.Scalar = "\u{200B}"

  /// Whether a character is a space for white space processing: a space, or
  /// a carriage return, which is treated as one.
  static func isSpace(_ character: Unicode.Scalar) -> Bool {
    character == space || character == carriageReturn
  }

  /// Whether a character is document white space.
  static func isWhiteSpace(_ character: Unicode.Scalar) -> Bool {
    isSpace(character) || character == tab || character == lineFeed
  }

  /// Whether spaces and tabs collapse under this value: `normal`, `nowrap`,
  /// and `pre-line` in terms of the `white-space` shorthand.
  static func collapsesSpaces(_ collapse: WhiteSpaceCollapse) -> Bool {
    switch collapse {
    case .collapse, .preserveBreaks: true
    case .breakSpaces, .preserve, .preserveSpaces: false
    }
  }

  /// Whether segment breaks are preserved as forced line breaks.
  ///
  /// [CSS Text 3, section 4.1.3](https://drafts.csswg.org/css-text-3/#line-break-transform):
  /// "When white-space is pre, pre-wrap, break-spaces, or pre-line, segment
  /// breaks are not collapsible and are instead transformed into a preserved
  /// line feed (U+000A)." `preserve-spaces` turns them into spaces
  /// ([CSS Text 4](https://drafts.csswg.org/css-text-4/#valdef-white-space-collapse-preserve-spaces)).
  static func preservesBreaks(_ collapse: WhiteSpaceCollapse) -> Bool {
    switch collapse {
    case .breakSpaces, .preserve, .preserveBreaks: true
    case .collapse, .preserveSpaces: false
    }
  }

  /// What Typesetting needs of a style's `white-space-collapse` and
  /// `text-wrap-mode` to break lines: whether they wrap, and whether spaces
  /// at the end of a line hang. Collapsing is done here (phase I) before
  /// Typesetting sees the text, so `preserve-breaks` (`pre-line`) and
  /// `collapse` differ to it only in the line feeds left in the text.
  ///
  /// [CSS Text 4, section 3](https://drafts.csswg.org/css-text-4/#white-space-property)
  /// gives the shorthand values these longhands come to.
  static func typesetting(_ style: ComputedStyle) -> Typesetting.WhiteSpace {
    let wraps = style.textWrapMode == .wrap
    switch style.whiteSpaceCollapse {
    case .breakSpaces: return wraps ? .breakSpaces : .pre
    case .collapse: return wraps ? .normal : .nowrap
    case .preserve, .preserveSpaces: return wraps ? .preWrap : .pre
    case .preserveBreaks: return wraps ? .preLine : .nowrap
    }
  }

  /// A style's `word-break`, for Typesetting.
  static func wordBreak(_ style: ComputedStyle) -> Typesetting.WordBreak {
    switch style.wordBreak {
    case .breakAll: .breakAll
    case .keepAll: .keepAll
    case .normal: .normal
    }
  }

  /// A style's `overflow-wrap`, for Typesetting.
  static func overflowWrap(_ style: ComputedStyle) -> Typesetting.OverflowWrap {
    switch style.overflowWrap {
    case .anywhere: .anywhere
    case .breakWord: .breakWord
    case .normal: .normal
    }
  }

  /// Whether `text` is nothing but white space that collapsing removes, so
  /// that it would vanish from any line it was alone on.
  static func collapsesAway(_ text: String, under collapse: WhiteSpaceCollapse) -> Bool {
    guard collapsesSpaces(collapse) else { return text.isEmpty }
    let breaksCollapse = !preservesBreaks(collapse)
    return text.unicodeScalars.allSatisfy {
      isSpace($0) || $0 == tab || (breaksCollapse && $0 == lineFeed)
    }
  }
}
