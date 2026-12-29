import StyleOutput

extension StyleComputer {
  /// The keyword properties, `display`, `opacity`, `baseline-shift`, and
  /// `z-index`: mostly "as specified".
  func computeKeyword(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    if case .keyword(let keyword) = value {
      computeKeyword(keyword, for: property, in: &style)
      return
    }
    switch (property, value) {
    case (.contain, .contain(let containment)):
      style.update(\.contain, to: containment)
    case (.whiteSpaceTrim, .whiteSpaceTrim(let trim)):
      style.update(\.whiteSpaceTrim, to: trim)
    case (.display, .display(let display)):
      style.update(\.display, to: display)
    case (.fontVariantEastAsian, .keywords(let keywords)):
      style.update(\.fontVariantEastAsian, to: FontVariantEastAsian(keywords: keywords) ?? .normal)
    case (.fontVariantLigatures, .keywords(let keywords)):
      style.update(\.fontVariantLigatures, to: FontVariantLigatures(keywords: keywords) ?? .normal)
    case (.fontVariantNumeric, .keywords(let keywords)):
      style.update(\.fontVariantNumeric, to: FontVariantNumeric(keywords: keywords) ?? .normal)
    case (.listStyleType, .listStyleType(let type)):
      style.update(\.listStyleType, to: type)
    case (.opacity, .number(let number)):
      // CSS Color 4, section 3.3: clamped to [0, 1] when computed.
      style.update(\.opacity, to: min(max(number, 0), 1))
    case (.floodOpacity, .number(let number)):
      // Filter Effects 1, `flood-opacity`: clamped to [0, 1] when computed.
      style.update(\.floodOpacity, to: min(max(number, 0), 1))
    case (.textSizeAdjust, .length(let length)):
      style.update(\.textSizeAdjust, to: .percent(length.percentage ?? 0))
    case (.scale, .scale(let scale)):
      style.update(\.scale, to: scale)
    case (.transform, .transform(let functions)):
      style.update(\.transform, to: transform(functions, in: style))
    case (.animationDelay, .times(let times)):
      style.update(\.animationDelay, to: times)
    case (.animationDuration, .times(let times)):
      // A duration may not be negative: a math function is clamped.
      style.update(\.animationDuration, to: times.map { max($0, 0) })
    case (.orphans, .integer(let integer)):
      style.update(\.orphans, to: integer)
    case (.widows, .integer(let integer)):
      style.update(\.widows, to: integer)
    case (.transitionDelay, .times(let times)):
      style.update(\.transitionDelay, to: times)
    case (.transitionDuration, .times(let times)):
      style.update(\.transitionDuration, to: times.map { max($0, 0) })
    case (.animationTimingFunction, .easingFunctions(let functions)):
      style.update(\.animationTimingFunction, to: functions)
    case (.transitionTimingFunction, .easingFunctions(let functions)):
      style.update(\.transitionTimingFunction, to: functions)
    case (.baselineShift, .length(let length)):
      // A percentage of the element's own line height stays one; Layout resolves it.
      style.update(\.baselineShift, to: .length(lengths(of: style).lengthPercentage(length)))
    case (.zIndex, .integer(let integer)):
      style.update(\.zIndex, to: .integer(integer))
    default:
      break
    }
  }

  private func computeKeyword(
    _ keyword: String, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch property {
    case .alignmentBaseline: set(\.alignmentBaseline, keyword, &style)
    case .baselineShift: style.update(\.baselineShift, to: Self.baselineShift(keyword))
    case .baselineSource: set(\.baselineSource, keyword, &style)
    case .borderBottomStyle: set(\.borderBottomStyle, keyword, &style)
    case .borderLeftStyle: set(\.borderLeftStyle, keyword, &style)
    case .borderRightStyle: set(\.borderRightStyle, keyword, &style)
    case .borderTopStyle: set(\.borderTopStyle, keyword, &style)
    case .boxSizing: set(\.boxSizing, keyword, &style)
    case .clear: set(\.clear, keyword, &style)
    case .colorInterpolationFilters: set(\.colorInterpolationFilters, keyword, &style)
    case .contain: style.update(\.contain, to: .none)
    case .contentVisibility: set(\.contentVisibility, keyword, &style)
    case .direction: set(\.direction, keyword, &style)
    case .dominantBaseline: set(\.dominantBaseline, keyword, &style)
    case .float: set(\.float, keyword, &style)
    case .fontVariantCaps: set(\.fontVariantCaps, keyword, &style)
    case .fontVariantEastAsian: style.update(\.fontVariantEastAsian, to: .normal)
    case .fontVariantEmoji: set(\.fontVariantEmoji, keyword, &style)
    case .fontVariantLigatures:
      style.update(\.fontVariantLigatures, to: keyword == "none" ? .none : .normal)
    case .fontVariantNumeric: style.update(\.fontVariantNumeric, to: .normal)
    case .fontVariantPosition: set(\.fontVariantPosition, keyword, &style)
    case .lineBreak: set(\.lineBreak, keyword, &style)
    case .listStylePosition: set(\.listStylePosition, keyword, &style)
    case .overflowAnchor: set(\.overflowAnchor, keyword, &style)
    case .overflowWrap: set(\.overflowWrap, keyword, &style)
    case .overflowX: set(\.overflowX, keyword, &style)
    case .overflowY: set(\.overflowY, keyword, &style)
    case .position: set(\.position, keyword, &style)
    case .textAlign: style.update(\.textAlign, to: textAlign(keyword))
    case .textSizeAdjust: style.update(\.textSizeAdjust, to: keyword == "none" ? .none : .auto)
    case .textWrapMode: set(\.textWrapMode, keyword, &style)
    case .textWrapStyle: set(\.textWrapStyle, keyword, &style)
    case .visibility: set(\.visibility, keyword, &style)
    case .whiteSpaceCollapse: set(\.whiteSpaceCollapse, keyword, &style)
    case .whiteSpaceTrim: style.update(\.whiteSpaceTrim, to: .none)
    case .wordBreak: set(\.wordBreak, keyword, &style)
    case .writingMode: set(\.writingMode, keyword, &style)
    case .zIndex: style.update(\.zIndex, to: .auto)
    default: break
    }
  }

  private func set<Value: RawRepresentable & Equatable>(
    _ keyPath: WritableKeyPath<ComputedStyle, Value>,
    _ keyword: String,
    _ style: inout ComputedStyle
  ) where Value.RawValue == String {
    if let value = Value(rawValue: keyword) { style.update(keyPath, to: value) }
  }

  /// `match-parent` "behaves the same as inherit (computes to its parent’s
  /// computed value) except that an inherited value of start or end is
  /// interpreted against the parent’s direction value and results in a
  /// computed value of either left or right. Computes to start when
  /// specified on the root element." (CSS Text 4, section 7.1.)
  private func textAlign(_ keyword: String) -> TextAlign {
    guard keyword == "match-parent" else { return TextAlign(rawValue: keyword) ?? .start }
    if isRoot { return .start }
    let isLeftToRight = parent.style.direction == .leftToRight
    switch parent.style.textAlign {
    case .start: return isLeftToRight ? .left : .right
    case .end: return isLeftToRight ? .right : .left
    case let other: return other
    }
  }

  private static func baselineShift(_ keyword: String) -> BaselineShift {
    switch keyword {
    case "bottom": .bottom
    case "center": .center
    case "sub": .sub
    case "super": .super
    case "top": .top
    default: .zero
    }
  }
}
