import StyleOutput

extension StyleComputer {
  /// `font-size`: CSS Fonts 4, section 2.5. "Computed value: an absolute
  /// length."
  /// `math` is MathML Core's: the parent's size times the scale factor for
  /// the change from the parent's `math-depth` to `mathDepth`.
  func fontSize(_ value: SpecifiedValue.FontSize, mathDepth: Int) -> Double {
    let parentSize = parent.style.fontSize
    switch value {
    case .math:
      return parentSize * mathScaleFactor(to: mathDepth)
    case .absolute(let keyword):
      return ComputedStyle.initial.fontSize * (Self.absoluteSizeFactors[keyword] ?? 1)
    case .larger:
      return parentSize * Self.relativeSizeRatio
    case .smaller:
      return parentSize / Self.relativeSizeRatio
    case .length(let length):
      return max(parentLengths.lengthPercentage(length).resolved(against: parentSize), 0)
    }
  }

  /// Section 2.5.1's scaling factors, against `medium`, which is the
  /// initial font size.
  static let absoluteSizeFactors: [String: Double] = [
    "large": 6.0 / 5,
    "medium": 1,
    "small": 8.0 / 9,
    "x-large": 3.0 / 2,
    "x-small": 3.0 / 4,
    "xx-large": 2,
    "xx-small": 3.0 / 5,
    "xxx-large": 3,
  ]

  /// `larger` and `smaller` "may instead use a simple ratio ... around
  /// 1.2–1.5"; 1.2 is what browsers use for sizes outside the keyword
  /// table.
  static let relativeSizeRatio = 1.2

  /// `font-weight`, with `bolder` and `lighter` from the table of section
  /// 2.2.1, against the parent's weight.
  func fontWeight(_ value: SpecifiedValue.FontWeight) -> Double {
    let inherited = parent.style.fontWeight
    switch value {
    case .number(let number):
      return number
    case .bolder:
      switch inherited {
      case ..<350: return max(inherited, 400)
      case ..<550: return 700
      case ..<900: return 900
      default: return inherited
      }
    case .lighter:
      switch inherited {
      case ..<100: return inherited
      case ..<550: return 100
      case ..<750: return 400
      default: return 700
      }
    }
  }

  /// `line-height`: a number stays a number; a length or percentage
  /// becomes a length (CSS 2, section 10.8.1: "Computed value: for
  /// <length> and <percentage> the absolute value; otherwise as
  /// specified"). Percentages refer to the element's own font size; `lh`
  /// and `rlh` resolve against the parent's line height (CSS Values 4,
  /// section 6.1.1).
  func lineHeight(_ value: SpecifiedValue, fontSize: Double) -> LineHeight? {
    switch value {
    case .keyword("normal"):
      return .normal
    case .number(let number):
      return .number(number)
    case .length(let length):
      var context = parentLengths
      context.fontSize = fontSize
      context.rootFontSize = root?.fontSize ?? fontSize
      let pixels = context.lengthPercentage(length).resolved(against: fontSize)
      return .length(pixels: max(pixels, 0))
    default:
      return nil
    }
  }
}
