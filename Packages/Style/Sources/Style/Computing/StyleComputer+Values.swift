import StyleOutput

extension StyleComputer {
  /// Computes one specified value into `style`. Each property's parser
  /// produces only the cases this reads for it.
  func computeValue(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch property {
    case .boxShadow, .textShadow:
      computeShadows(value, for: property, in: &style)
    case .backgroundAttachment, .backgroundClip, .backgroundImage, .backgroundOrigin,
      .backgroundPositionX, .backgroundPositionY, .backgroundRepeat, .backgroundSize,
      .objectPosition:
      computeBackground(value, for: property, in: &style)
    case .fontFamily, .fontFeatureSettings, .fontSize, .fontStretch, .fontStyle, .fontWeight,
      .lineHeight:
      computeFont(value, for: property, in: &style)
    case .backgroundColor, .borderBottomColor, .borderLeftColor, .borderRightColor,
      .borderTopColor, .color, .floodColor, .lightingColor, .textDecorationColor,
      .webkitTextFillColor:
      computeColor(value, for: property, in: &style)
    case .borderBottomLeftRadius, .borderBottomRightRadius, .borderTopLeftRadius,
      .borderTopRightRadius:
      computeRadius(value, for: property, in: &style)
    case .textDecorationLine, .textDecorationStyle, .textDecorationThickness,
      .textUnderlineOffset:
      computeDecoration(value, for: property, in: &style)
    case .borderBottomWidth, .borderLeftWidth, .borderRightWidth, .borderTopWidth:
      guard let side = BorderWidths.sides.first(where: { $0.width == property }) else { return }
      style.update(side.keyPath, to: borderWidth(value, in: style))
    case .bottom, .height, .left, .marginBottom, .marginLeft, .marginRight, .marginTop,
      .maxHeight, .maxWidth, .minHeight, .minWidth, .paddingBottom, .paddingLeft,
      .paddingRight, .paddingTop, .right, .top, .width:
      computeSize(value, for: property, in: &style)
    case .counterIncrement, .counterReset, .counterSet:
      computeCounters(value, for: property, in: &style)
    case .columnSpan, .hyphenateLimitChars, .hyphenateLimitLines, .initialLetter, .maxLines,
      .textCombineUpright, .webkitLineClamp:
      computeLineCount(value, for: property, in: &style)
    case .offsetAnchor, .offsetDistance, .offsetPath, .offsetPosition, .offsetRotate:
      computeMotion(value, for: property, in: &style)
    case .mathDepth, .mathShift, .mathStyle:
      computeMath(value, for: property, in: &style)
    case .overscrollBehaviorX, .overscrollBehaviorY, .overscrollContainerType, .scrollbarColor,
      .scrollbarWidth:
      computeScroll(value, for: property, in: &style)
    case .letterSpacing, .tabSize, .textIndent, .wordSpacing:
      computeTextSpacing(value, for: property, in: &style)
    case .scrollInitialTarget, .scrollMarginBottom, .scrollMarginLeft, .scrollMarginRight,
      .scrollMarginTop, .scrollPaddingBottom, .scrollPaddingLeft, .scrollPaddingRight,
      .scrollPaddingTop, .scrollSnapAlign, .scrollSnapStop, .scrollSnapType:
      computeSnap(value, for: property, in: &style)
    default:
      computeLayoutValue(value, for: property, in: &style)
    }
  }

  /// The alignment, table, flex, and grid properties, `overflow-clip-margin`, and the
  /// transform ones, then the rest as keywords.
  private func computeLayoutValue(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch property {
    case .alignContent, .alignItems, .alignSelf, .justifyContent, .justifyItems, .justifySelf:
      computeAlignment(value, for: property, in: &style)
    case .aspectRatio:
      if case .aspectRatio(let ratio) = value { style.update(\.aspectRatio, to: ratio) }
    case .borderCollapse, .borderSpacing, .captionSide, .emptyCells, .tableLayout:
      computeTable(value, for: property, in: &style)
    case .columnGap, .flexBasis, .flexDirection, .flexGrow, .flexShrink, .flexWrap, .order,
      .rowGap:
      computeFlex(value, for: property, in: &style)
    case .gridAutoColumns, .gridAutoFlow, .gridAutoRows, .gridColumnEnd, .gridColumnStart,
      .gridRowEnd, .gridRowStart, .gridTemplateAreas, .gridTemplateColumns, .gridTemplateRows:
      computeGrid(value, for: property, in: &style)
    case .overflowClipMarginBottom, .overflowClipMarginLeft, .overflowClipMarginRight,
      .overflowClipMarginTop:
      computeOverflowClipMargin(value, for: property, in: &style)
    case .transform, .transformOrigin:
      computeTransform(value, in: &style)
    default:
      computeKeyword(value, for: property, in: &style)
    }
  }

  private func computeFont(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch (property, value) {
    case (.fontFamily, .fontFamily(let families)):
      style.update(\.fontFamily, to: families.isEmpty ? ComputedStyle.initial.fontFamily : families)
    case (.fontSize, .fontSize(let size)):
      style.update(\.fontSize, to: fontSize(size, mathDepth: style.mathDepth))
    case (.fontFeatureSettings, .fontFeatureSettings(let settings)):
      style.update(\.fontFeatureSettings, to: settings)
    case (.fontStretch, .number(let percent)):
      style.update(\.fontStretch, to: percent)
    case (.fontStyle, .fontStyle(let fontStyle)):
      style.update(\.fontStyle, to: fontStyle)
    case (.fontWeight, .fontWeight(let weight)):
      style.update(\.fontWeight, to: fontWeight(weight))
    case (.lineHeight, _):
      if let lineHeight = lineHeight(value, fontSize: style.fontSize) {
        style.update(\.lineHeight, to: lineHeight)
      }
    default:
      break
    }
  }

  /// `color` resolves `currentcolor` to the parent's color (CSS Color 4,
  /// section 15.5: "In the color property, the used value of currentcolor
  /// is the resolved inherited value"), since `StyleOutput` promises that
  /// `color` is never `currentcolor`; other color properties keep it.
  private func computeColor(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    guard case .color(let color) = value else { return }
    switch property {
    case .backgroundColor: style.update(\.backgroundColor, to: color)
    case .borderBottomColor: style.update(\.borderBottomColor, to: color)
    case .borderLeftColor: style.update(\.borderLeftColor, to: color)
    case .borderRightColor: style.update(\.borderRightColor, to: color)
    case .borderTopColor: style.update(\.borderTopColor, to: color)
    case .color: style.update(\.color, to: color.resolved(currentColor: parent.style.color))
    case .floodColor: style.update(\.floodColor, to: color)
    case .lightingColor: style.update(\.lightingColor, to: color)
    case .textDecorationColor: style.update(\.textDecorationColor, to: color)
    case .webkitTextFillColor: style.update(\.webkitTextFillColor, to: color)
    default: break
    }
  }

  /// `<line-width>`: `thin`, `medium`, and `thick` are 1, 3, and 5 pixels
  /// (CSS Backgrounds 3, section 3.3), and the result is snapped as a line
  /// width (CSS Values 4, section 6).
  private func borderWidth(_ value: SpecifiedValue, in style: ComputedStyle) -> Double {
    let pixels: Double
    switch value {
    case .keyword("thin"): pixels = 1
    case .keyword("thick"): pixels = 5
    case .length(let length): pixels = max(lengths(of: style).pixels(length), 0)
    default: pixels = 3
    }
    return Self.snapAsLineWidth(pixels, devicePixelsPerPixel: environment.resolution)
  }

  /// "To snap a length as a line width": a whole number of device pixels
  /// stays; more than 0 and less than 1 device pixel becomes 1; anything
  /// else is rounded toward zero to whole device pixels.
  static func snapAsLineWidth(_ pixels: Double, devicePixelsPerPixel: Double) -> Double {
    let devicePixels = pixels * devicePixelsPerPixel
    if devicePixels == devicePixels.rounded() { return pixels }
    if devicePixels > 0, devicePixels < 1 { return 1 / devicePixelsPerPixel }
    return devicePixels.rounded(.towardZero) / devicePixelsPerPixel
  }
}

/// The four border sides' width, style, and color properties.
enum BorderWidths {
  struct Side: Sendable {
    var width: StyleProperty
    var style: KeyPath<ComputedStyle, LineStyle> & Sendable
    var keyPath: WritableKeyPath<ComputedStyle, Double> & Sendable
  }

  static let sides: [Side] = [
    Side(width: .borderTopWidth, style: \.borderTopStyle, keyPath: \.borderTopWidth),
    Side(width: .borderRightWidth, style: \.borderRightStyle, keyPath: \.borderRightWidth),
    Side(width: .borderBottomWidth, style: \.borderBottomStyle, keyPath: \.borderBottomWidth),
    Side(width: .borderLeftWidth, style: \.borderLeftStyle, keyPath: \.borderLeftWidth),
  ]
}
