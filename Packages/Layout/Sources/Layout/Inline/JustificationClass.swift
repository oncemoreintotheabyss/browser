import ICU

/// How a character takes part in justification
/// ([CSS Text 3, Appendix D](https://drafts.csswg.org/css-text-3/#script-groups)).
enum JustificationClass {
  /// Chinese, Japanese and Yi text, and wide characters by extension.
  case block

  /// Scripts that "prioritize stretching spaces, but comfortably admit
  /// inter-character spacing": Thai and its neighbors, and here Hangul, since
  /// Korean puts spaces between its words.
  case clustered

  /// Scripts that "do not admit gaps between their letters": Arabic and the
  /// like.
  case cursive

  /// A word separator, which widens itself.
  case space

  case other

  /// The class of a character, or nil for a symbol or punctuation mark that
  /// has none of its own, which "is generally treated the same as a
  /// typographic letter unit of the same script" (section 6.4.2): an emoji, or
  /// a mark as wide as the text around it, such as U+2026 HORIZONTAL ELLIPSIS.
  init?(_ scalar: Unicode.Scalar) {
    if scalar.isWordSeparator {
      self = .space
    } else if scalar.properties.isEmojiPresentation || scalar.isAmbiguousMark {
      return nil
    } else if Self.clusteredScripts.contains(scalar.script) {
      self = .clustered
    } else if Self.cursiveScripts.contains(scalar.script) {
      self = .cursive
    } else {
      self = scalar.isWide ? .block : .other
    }
  }

  private static let clusteredScriptNames = [
    "Hangul", "Khmer", "Lana", "Lao", "Myanmar", "New_Tai_Lue", "Tai_Le", "Tai_Viet", "Thai",
  ]

  private static let cursiveScriptNames = [
    "Arabic", "Hanifi_Rohingya", "Mandaic", "Mongolian", "Nko", "Phags_Pa", "Syriac",
  ]

  private static let clusteredScripts = scripts(named: clusteredScriptNames)
  private static let cursiveScripts = scripts(named: cursiveScriptNames)

  private static func scripts(named names: [String]) -> Set<Int32> {
    Set(names.map { u_getPropertyValueEnum(UCHAR_SCRIPT, $0) })
  }
}

extension Unicode.Scalar {
  /// U+0020 SPACE and U+00A0 NO-BREAK SPACE.
  var isWordSeparator: Bool { value == 0x20 || value == 0xA0 }

  /// Dashes and leaders, which are never pulled apart from one another
  /// (CSS Text 3, section 6.4.2).
  var isDashOrLeader: Bool {
    switch value {
    case 0x2014, 0x2015, 0x2025, 0x2026: true
    default: false
    }
  }

  fileprivate var script: Int32 { u_getIntPropertyValue(UChar32(value), UCHAR_SCRIPT) }

  private var eastAsianWidth: Int32 {
    u_getIntPropertyValue(UChar32(value), UCHAR_EAST_ASIAN_WIDTH)
  }

  /// Wide, fullwidth, or a halfwidth form of a wide character.
  fileprivate var isWide: Bool {
    [U_EA_FULLWIDTH, U_EA_HALFWIDTH, U_EA_WIDE].contains { Int32($0.rawValue) == eastAsianWidth }
  }

  /// A symbol or punctuation mark that is wide only in East Asian text.
  fileprivate var isAmbiguousMark: Bool {
    guard eastAsianWidth == Int32(U_EA_AMBIGUOUS.rawValue) else { return false }
    return switch properties.generalCategory {
    case .closePunctuation, .connectorPunctuation, .currencySymbol, .dashPunctuation,
      .finalPunctuation, .initialPunctuation, .mathSymbol, .modifierSymbol, .openPunctuation,
      .otherPunctuation, .otherSymbol:
      true
    default: false
    }
  }
}
