import StyleOutput

/// Keyword properties, fonts, and the other properties that are not
/// colors or sizes, as CSS text.
enum KeywordSerialization {
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String {
    switch property {
    case .alignmentBaseline: style.alignmentBaseline.rawValue
    case .baselineShift: baselineShift(style.baselineShift)
    case .baselineSource: style.baselineSource.rawValue
    case .boxSizing: style.boxSizing.rawValue
    case .clear: style.clear.rawValue
    case .contain: contain(style.contain)
    case .contentVisibility: style.contentVisibility.rawValue
    case .counterIncrement: counters(style.counterIncrement)
    case .counterReset: counters(style.counterReset)
    case .counterSet: counters(style.counterSet)
    case .direction: style.direction.rawValue
    case .display: style.display.keyword ?? "\(style.display)"
    case .dominantBaseline: style.dominantBaseline.rawValue
    case .float: style.float.rawValue
    case .fontFamily: style.fontFamily.map(FontFamilySerialization.family).joined(separator: ", ")
    case .fontFeatureSettings: featureSettings(style.fontFeatureSettings)
    case .fontSize: ComputedValueSerialization.pixels(style.fontSize)
    case .fontStretch: ComputedValueSerialization.number(style.fontStretch) + "%"
    case .fontStyle: fontStyle(style.fontStyle)
    case .fontWeight: ComputedValueSerialization.number(style.fontWeight)
    case .letterSpacing:
      // `normal` computes to zero (CSS Text 4, section 8.2), which engines give as `normal`.
      style.letterSpacing == 0 ? "normal" : ComputedValueSerialization.pixels(style.letterSpacing)
    case .lineBreak: style.lineBreak.rawValue
    case .lineHeight: lineHeight(style.lineHeight)
    case .listStylePosition: style.listStylePosition.rawValue
    case .listStyleType: listStyleType(style.listStyleType)
    case .opacity: ComputedValueSerialization.number(style.opacity)
    case .overflowWrap: style.overflowWrap.rawValue
    case .overflowX: style.overflowX.rawValue
    case .overflowY: style.overflowY.rawValue
    case .position: style.position.rawValue
    case .scale: scale(style.scale)
    case .tabSize: tabSize(style.tabSize)
    case .textAlign: style.textAlign.rawValue
    case .textDecorationLine: decorationLine(style.textDecorationLine)
    case .textDecorationStyle: style.textDecorationStyle.rawValue
    case .textDecorationThickness: decorationThickness(style.textDecorationThickness)
    case .textUnderlineOffset: underlineOffset(style.textUnderlineOffset)
    case .textWrapMode: style.textWrapMode.rawValue
    case .textWrapStyle: style.textWrapStyle.rawValue
    case .visibility: style.visibility.rawValue
    case .whiteSpaceCollapse: style.whiteSpaceCollapse.rawValue
    case .whiteSpaceTrim: TextShorthandSerialization.whiteSpaceTrim(style.whiteSpaceTrim)
    case .wordBreak: style.wordBreak.rawValue
    case .wordSpacing: ComputedValueSerialization.pixels(style.wordSpacing)
    case .writingMode: style.writingMode.rawValue
    case .zIndex: zIndex(style.zIndex)
    default: lineCount(of: property, in: style)
    }
  }

  /// The properties that count lines or characters, and `initial-letter`.
  private static func lineCount(of property: StyleProperty, in style: ComputedStyle) -> String {
    switch property {
    case .columnSpan: columnSpan(style.columnSpan)
    case .hyphenateLimitChars: hyphenateLimitChars(style.hyphenateLimitChars)
    case .hyphenateLimitLines: hyphenateLimitLines(style.hyphenateLimitLines)
    case .initialLetter: initialLetter(style.initialLetter)
    case .maxLines: maxLines(style.maxLines)
    case .orphans: String(style.orphans)
    case .textCombineUpright: textCombineUpright(style.textCombineUpright)
    case .widows: String(style.widows)
    default: fontVariant(of: property, in: style)
    }
  }

  /// The `font-variant-*` longhands.
  private static func fontVariant(of property: StyleProperty, in style: ComputedStyle) -> String {
    switch property {
    case .fontVariantCaps: style.fontVariantCaps.rawValue
    case .fontVariantEastAsian: keywords(style.fontVariantEastAsian.keywords)
    case .fontVariantEmoji: style.fontVariantEmoji.rawValue
    case .fontVariantLigatures: keywords(style.fontVariantLigatures.keywords)
    case .fontVariantNumeric: keywords(style.fontVariantNumeric.keywords)
    case .fontVariantPosition: style.fontVariantPosition.rawValue
    default: ScrollSerialization.value(of: property, in: style)
    }
  }

  private static func decorationLine(_ line: TextDecorationLine) -> String {
    let keywords = [
      line.underline ? "underline" : nil, line.overline ? "overline" : nil,
      line.lineThrough ? "line-through" : nil, line.blink ? "blink" : nil,
    ].compactMap(\.self)
    return keywords.isEmpty ? "none" : keywords.joined(separator: " ")
  }

  /// `none`, or each counter's name and integer: `chapter 1 page 0`,
  /// `reversed(list-item)` when a reversed reset has none.
  private static func counters(_ changes: [CounterChange]) -> String {
    guard !changes.isEmpty else { return "none" }
    return changes.map { change in
      let name = change.isReversed ? "reversed(\(change.name))" : change.name
      return change.value.map { "\(name) \($0)" } ?? name
    }.joined(separator: " ")
  }

  /// `strict` and `content` for the kinds they stand for, as browsers
  /// serialize them; otherwise the kinds in the grammar's order.
  private static func contain(_ containment: Containment) -> String {
    switch containment {
    case .none: return "none"
    case .strict: return "strict"
    case .content: return "content"
    default: break
    }
    let keywords = [
      containment.size ? "size" : nil, containment.inlineSize ? "inline-size" : nil,
      containment.layout ? "layout" : nil, containment.style ? "style" : nil,
      containment.paint ? "paint" : nil,
    ].compactMap(\.self)
    return keywords.joined(separator: " ")
  }

  private static func decorationThickness(_ thickness: TextDecorationThickness) -> String {
    switch thickness {
    case .auto: "auto"
    case .fromFont: "from-font"
    case .length(let pixels): ComputedValueSerialization.pixels(pixels)
    }
  }

  private static func underlineOffset(_ offset: TextUnderlineOffset) -> String {
    switch offset {
    case .auto: "auto"
    case .length(let pixels): ComputedValueSerialization.pixels(pixels)
    }
  }

  /// `normal`, or each tag quoted with its value, the value left out when
  /// it is 1: `"liga" 0, "ss01"`. Tags hold no quotes or backslashes to
  /// escape but the ones written, which are escaped.
  static func featureSettings(_ settings: [FontFeatureSetting]) -> String {
    guard !settings.isEmpty else { return "normal" }
    return settings.map { setting in
      let escaped = setting.tag.replacing("\\", with: "\\\\").replacing("\"", with: "\\\"")
      let tag = "\"" + escaped + "\""
      return setting.value == 1 ? tag : tag + " " + String(setting.value)
    }.joined(separator: ", ")
  }

  /// A set of keywords in the order the grammar lists them; `normal` when empty.
  private static func keywords(_ keywords: [String]) -> String {
    keywords.isEmpty ? "normal" : keywords.joined(separator: " ")
  }

  private static func fontStyle(_ style: FontStyle) -> String {
    switch style {
    case .italic: "italic"
    case .normal: "normal"
    // An oblique of no angle is `normal`, as engines give it and WPT expects.
    case .oblique(0): "normal"
    case .oblique(let degrees): "oblique \(ComputedValueSerialization.number(degrees))deg"
    }
  }

  private static func listStyleType(_ type: ListStyleType) -> String {
    switch type {
    case .counterStyle(let name): name
    case .none: "none"
    case .string(let text): "\"\(text)\""
    }
  }

  private static func tabSize(_ tabSize: TabSize) -> String {
    switch tabSize {
    case .length(let pixels): ComputedValueSerialization.pixels(pixels)
    case .number(let number): ComputedValueSerialization.number(number)
    }
  }

  private static func lineHeight(_ lineHeight: LineHeight) -> String {
    switch lineHeight {
    case .length(let pixels): ComputedValueSerialization.pixels(pixels)
    case .normal: "normal"
    case .number(let number): ComputedValueSerialization.number(number)
    }
  }

  private static func baselineShift(_ value: BaselineShift) -> String {
    switch value {
    case .bottom: "bottom"
    case .center: "center"
    case .length(let length): ComputedValueSerialization.lengthPercentage(length)
    case .sub: "sub"
    case .super: "super"
    case .top: "top"
    }
  }

  /// The factors, z left out when it is 1 and then y when it is x, as a
  /// `scale` written that way means.
  private static func scale(_ value: Scale) -> String {
    guard case .factors(let scaleX, let scaleY, let scaleZ) = value else { return "none" }
    let numbers = [scaleX, scaleY, scaleZ].map(ComputedValueSerialization.number)
    if scaleZ != 1 { return numbers.joined(separator: " ") }
    return scaleX == scaleY ? numbers[0] : numbers[0] + " " + numbers[1]
  }

  private static func zIndex(_ value: ZIndex) -> String {
    switch value {
    case .auto: "auto"
    case .integer(let integer): String(integer)
    }
  }

  private static func columnSpan(_ value: ColumnSpan) -> String {
    switch value {
    case .none: "none"
    case .all: "all"
    case .integer(let integer): String(integer)
    }
  }

  /// The shortest form that fills in to the same three limits: the third
  /// left out when it is the second, then the second when it is `auto`.
  private static func hyphenateLimitChars(_ limits: HyphenationCharacterLimits) -> String {
    var values = [limits.word, limits.before, limits.after]
    if values[2] == values[1] { values.removeLast() }
    if values.count == 2, values[1] == nil { values.removeLast() }
    return values.map { $0.map(String.init) ?? "auto" }.joined(separator: " ")
  }

  private static func textCombineUpright(_ value: TextCombineUpright) -> String {
    switch value {
    case .none: "none"
    case .all: "all"
    case .digits(let count): "digits \(count)"
    }
  }

  private static func hyphenateLimitLines(_ value: HyphenationLineLimit) -> String {
    switch value {
    case .noLimit: "no-limit"
    case .integer(let integer): String(integer)
    }
  }

  private static func initialLetter(_ value: InitialLetter) -> String {
    switch value {
    case .normal: "normal"
    case .letter(let size, let sink): "\(ComputedValueSerialization.number(size)) \(sink)"
    }
  }

  private static func maxLines(_ value: MaximumLines) -> String {
    switch value {
    case .none: "none"
    case .integer(let integer): String(integer)
    }
  }
}
