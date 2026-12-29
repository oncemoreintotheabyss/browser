import CSSParser
import StyleOutput

/// The font longhands: CSS Fonts 4, sections 2.1 to 2.5, and `line-height`
/// (CSS Inline 3, section 5.1, as CSS 2, section 10.8.1, defines it).
enum FontProperties {
  static let fontFamily = PropertyDefinition.longhand(.fontFamily) { cursor in
    familyList(&cursor).map(SpecifiedValue.fontFamily)
  }
  static let fontSize = PropertyDefinition.longhand(.fontSize, size)
  static let fontStyle = PropertyDefinition.longhand(.fontStyle, style)
  static let fontWeight = PropertyDefinition.longhand(.fontWeight, weight)
  /// `font-stretch` is a legacy name alias of `font-width` (section
  /// 2.3.1); both set the one longhand.
  static let fontWidth = PropertyDefinition.longhand(.fontStretch, width)
  static let lineHeight = PropertyDefinition.longhand(.lineHeight, lineHeightValue)

  /// `<absolute-size>`, section 2.5.1.
  static let absoluteSizes: Set<String> = [
    "large", "medium", "small", "x-large", "x-small", "xx-large", "xx-small", "xxx-large",
  ]

  /// `<absolute-size> | <relative-size> | <length-percentage [0,∞]> | math`.
  static func size(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if let keyword = cursor.nextKeyword {
      let size: SpecifiedValue.FontSize
      switch keyword {
      case "larger": size = .larger
      case "math": size = .math
      case "smaller": size = .smaller
      case _ where absoluteSizes.contains(keyword): size = .absolute(keyword)
      default: return nil
      }
      _ = cursor.consume()
      return .fontSize(size)
    }
    return cursor.consumeLength(allowsPercentage: true, range: .nonNegative).map {
      .fontSize(.length($0))
    }
  }

  /// `normal | italic | oblique <angle [-90deg,90deg]>?`, section 2.4.
  /// `oblique` alone is 14 degrees. `left` and `right` are not supported.
  static func style(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    guard let keyword = cursor.nextKeyword else { return nil }
    switch keyword {
    case "italic":
      _ = cursor.consume()
      return .fontStyle(.italic)
    case "normal":
      _ = cursor.consume()
      return .fontStyle(.normal)
    case "oblique":
      _ = cursor.consume()
      var angle = cursor
      let isMathFunction = Self.isMathFunction(angle.next)
      guard let degrees = angle.consumeAngle() else { return .fontStyle(.oblique(degrees: 14)) }
      guard isMathFunction || (-90...90).contains(degrees) else { return nil }
      cursor = angle
      return .fontStyle(.oblique(degrees: min(max(degrees, -90), 90)))
    default:
      return nil
    }
  }

  /// `normal | bold | <number [1,1000]> | bolder | lighter`, section 2.2.
  static func weight(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if let keyword = cursor.nextKeyword {
      let weight: SpecifiedValue.FontWeight
      switch keyword {
      case "bold": weight = .number(700)
      case "bolder": weight = .bolder
      case "lighter": weight = .lighter
      case "normal": weight = .number(400)
      default: return nil
      }
      _ = cursor.consume()
      return .fontWeight(weight)
    }
    let isMathFunction = Self.isMathFunction(cursor.next)
    guard let number = cursor.attempt({ $0.consumeNumber() }) else { return nil }
    if isMathFunction { return .fontWeight(.number(min(max(number, 1), 1000))) }
    return (1...1000).contains(number) ? .fontWeight(.number(number)) : nil
  }

  /// Whether `value` is a function, which a numeric grammar only takes as a math function. Its
  /// result may be out of the grammar's range, and is clamped (CSS Values 4, section 10.12).
  static func isMathFunction(_ value: CSSComponentValue?) -> Bool {
    if case .function = value { true } else { false }
  }

  /// The keywords of `font-width` and their percentages, section 2.3.
  static let widthKeywords: [String: Double] = [
    "condensed": 75,
    "expanded": 125,
    "extra-condensed": 62.5,
    "extra-expanded": 150,
    "normal": 100,
    "semi-condensed": 87.5,
    "semi-expanded": 112.5,
    "ultra-condensed": 50,
    "ultra-expanded": 200,
  ]

  /// `normal | <percentage [0,∞]> | <keyword>`, as a percentage.
  static func width(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if let keyword = cursor.nextKeyword, let percent = widthKeywords[keyword] {
      _ = cursor.consume()
      return .number(percent)
    }
    let isMathFunction = Self.isMathFunction(cursor.next)
    guard let percent = cursor.attempt({ $0.consumePercentage() }) else { return nil }
    if isMathFunction { return .number(max(percent, 0)) }
    return percent >= 0 ? .number(percent) : nil
  }

  /// `normal | <number [0,∞]> | <length-percentage [0,∞]>`.
  static func lineHeightValue(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("normal") { return .keyword("normal") }
    if case .number(let number) = cursor.next?.tokenKind {
      guard number.value >= 0 else { return nil }
      _ = cursor.consume()
      return .number(number.value)
    }
    if let length = cursor.consumeLength(allowsPercentage: true, range: .nonNegative) {
      return .length(length)
    }
    return cursor.consumeNumber(range: .nonNegative).map(SpecifiedValue.number)
  }
}
