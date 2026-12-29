/// Every property a ``ComputedStyle`` holds, named as CSS names it. All are
/// longhands, and all are physical: Style maps the logical properties
/// (`margin-inline-start`) onto these.
///
/// The raw value is the CSS property name, which is also the property's key
/// in a computed style's JSON. One case per line, in alphabetical order.
public enum StyleProperty: String, Sendable, Hashable, Codable, CaseIterable, CodingKey {
  case alignContent = "align-content"
  case alignItems = "align-items"
  case alignSelf = "align-self"
  case alignmentBaseline = "alignment-baseline"
  case animationDelay = "animation-delay"
  case animationDuration = "animation-duration"
  case animationTimingFunction = "animation-timing-function"
  case backgroundAttachment = "background-attachment"
  case backgroundClip = "background-clip"
  case backgroundColor = "background-color"
  case backgroundImage = "background-image"
  case backgroundOrigin = "background-origin"
  case backgroundPositionX = "background-position-x"
  case backgroundPositionY = "background-position-y"
  case backgroundRepeat = "background-repeat"
  case backgroundSize = "background-size"
  case baselineShift = "baseline-shift"
  case baselineSource = "baseline-source"
  case borderBottomColor = "border-bottom-color"
  case borderBottomLeftRadius = "border-bottom-left-radius"
  case borderBottomRightRadius = "border-bottom-right-radius"
  case borderBottomStyle = "border-bottom-style"
  case borderBottomWidth = "border-bottom-width"
  case borderLeftColor = "border-left-color"
  case borderLeftStyle = "border-left-style"
  case borderLeftWidth = "border-left-width"
  case borderRightColor = "border-right-color"
  case borderRightStyle = "border-right-style"
  case borderRightWidth = "border-right-width"
  case borderTopColor = "border-top-color"
  case borderTopLeftRadius = "border-top-left-radius"
  case borderTopRightRadius = "border-top-right-radius"
  case borderTopStyle = "border-top-style"
  case borderTopWidth = "border-top-width"
  case bottom
  case boxShadow = "box-shadow"
  case boxSizing = "box-sizing"
  case clear
  case color
  case colorInterpolationFilters = "color-interpolation-filters"
  case columnGap = "column-gap"
  case columnSpan = "column-span"
  case contain
  case contentVisibility = "content-visibility"
  case counterIncrement = "counter-increment"
  case counterReset = "counter-reset"
  case counterSet = "counter-set"
  case direction
  case display
  case dominantBaseline = "dominant-baseline"
  case flexBasis = "flex-basis"
  case flexDirection = "flex-direction"
  case flexGrow = "flex-grow"
  case flexShrink = "flex-shrink"
  case flexWrap = "flex-wrap"
  case float
  case floodColor = "flood-color"
  case floodOpacity = "flood-opacity"
  case fontFamily = "font-family"
  case fontFeatureSettings = "font-feature-settings"
  case fontSize = "font-size"
  case fontStretch = "font-stretch"
  case fontStyle = "font-style"
  case fontVariantCaps = "font-variant-caps"
  case fontVariantEastAsian = "font-variant-east-asian"
  case fontVariantEmoji = "font-variant-emoji"
  case fontVariantLigatures = "font-variant-ligatures"
  case fontVariantNumeric = "font-variant-numeric"
  case fontVariantPosition = "font-variant-position"
  case fontWeight = "font-weight"
  case gridAutoColumns = "grid-auto-columns"
  case gridAutoFlow = "grid-auto-flow"
  case gridAutoRows = "grid-auto-rows"
  case gridColumnEnd = "grid-column-end"
  case gridColumnStart = "grid-column-start"
  case gridRowEnd = "grid-row-end"
  case gridRowStart = "grid-row-start"
  case gridTemplateAreas = "grid-template-areas"
  case gridTemplateColumns = "grid-template-columns"
  case gridTemplateRows = "grid-template-rows"
  case height
  case hyphenateLimitChars = "hyphenate-limit-chars"
  case hyphenateLimitLines = "hyphenate-limit-lines"
  case initialLetter = "initial-letter"
  case justifyContent = "justify-content"
  case justifyItems = "justify-items"
  case justifySelf = "justify-self"
  case left
  case letterSpacing = "letter-spacing"
  case lightingColor = "lighting-color"
  case lineBreak = "line-break"
  case lineHeight = "line-height"
  case listStylePosition = "list-style-position"
  case listStyleType = "list-style-type"
  case marginBottom = "margin-bottom"
  case marginLeft = "margin-left"
  case marginRight = "margin-right"
  case marginTop = "margin-top"
  case mathDepth = "math-depth"
  case mathShift = "math-shift"
  case mathStyle = "math-style"
  case maxHeight = "max-height"
  case maxLines = "max-lines"
  case maxWidth = "max-width"
  case minHeight = "min-height"
  case minWidth = "min-width"
  case objectPosition = "object-position"
  case opacity
  case order
  case orphans
  case overflowAnchor = "overflow-anchor"
  case overflowWrap = "overflow-wrap"
  case overflowX = "overflow-x"
  case overflowY = "overflow-y"
  case paddingBottom = "padding-bottom"
  case paddingLeft = "padding-left"
  case paddingRight = "padding-right"
  case paddingTop = "padding-top"
  case position
  case right
  case rowGap = "row-gap"
  case scale
  case scrollbarColor = "scrollbar-color"
  case scrollbarWidth = "scrollbar-width"
  case tabSize = "tab-size"
  case textAlign = "text-align"
  case textCombineUpright = "text-combine-upright"
  case textDecorationColor = "text-decoration-color"
  case textDecorationLine = "text-decoration-line"
  case textDecorationStyle = "text-decoration-style"
  case textDecorationThickness = "text-decoration-thickness"
  case textShadow = "text-shadow"
  case textSizeAdjust = "text-size-adjust"
  case textUnderlineOffset = "text-underline-offset"
  case textWrapMode = "text-wrap-mode"
  case textWrapStyle = "text-wrap-style"
  case top
  case transform
  case transitionDelay = "transition-delay"
  case transitionDuration = "transition-duration"
  case transitionTimingFunction = "transition-timing-function"
  case visibility
  case webkitTextFillColor = "-webkit-text-fill-color"
  case whiteSpaceCollapse = "white-space-collapse"
  case whiteSpaceTrim = "white-space-trim"
  case widows
  case width
  case wordBreak = "word-break"
  case wordSpacing = "word-spacing"
  case writingMode = "writing-mode"
  case zIndex = "z-index"

  /// Whether a child takes its parent's computed value when no declaration
  /// sets the property, as each property's definition table says under
  /// "Inherited". When this is false the child takes the initial value.
  ///
  /// Every case is listed, so adding a property means deciding this.
  public var isInherited: Bool {
    switch self {
    case .color,
      .colorInterpolationFilters,
      .direction,
      .dominantBaseline,
      .fontFamily,
      .fontFeatureSettings,
      .fontSize,
      .fontStretch,
      .fontStyle,
      .fontVariantCaps,
      .fontVariantEastAsian,
      .fontVariantEmoji,
      .fontVariantLigatures,
      .fontVariantNumeric,
      .fontVariantPosition,
      .fontWeight,
      .hyphenateLimitChars,
      .hyphenateLimitLines,
      .letterSpacing,
      .lineBreak,
      .lineHeight,
      .listStylePosition,
      .listStyleType,
      .mathDepth,
      .mathShift,
      .mathStyle,
      .orphans,
      .overflowWrap,
      .scrollbarColor,
      .tabSize,
      .textAlign,
      .textCombineUpright,
      .textShadow,
      .textSizeAdjust,
      .textWrapMode,
      .textWrapStyle,
      .visibility,
      .webkitTextFillColor,
      .whiteSpaceCollapse,
      .widows,
      .wordBreak,
      .wordSpacing,
      .writingMode:
      true
    case .alignContent, .alignItems, .alignSelf, .alignmentBaseline,
      .animationDelay, .animationDuration, .animationTimingFunction,
      .backgroundAttachment, .backgroundClip, .backgroundColor, .backgroundImage,
      .backgroundOrigin, .backgroundPositionX, .backgroundPositionY, .backgroundRepeat,
      .backgroundSize, .baselineShift, .baselineSource,
      .borderBottomColor, .borderBottomStyle, .borderBottomWidth,
      .borderBottomLeftRadius, .borderBottomRightRadius,
      .borderLeftColor, .borderLeftStyle, .borderLeftWidth,
      .borderRightColor, .borderRightStyle, .borderRightWidth,
      .borderTopColor, .borderTopStyle, .borderTopWidth,
      .borderTopLeftRadius, .borderTopRightRadius,
      .bottom,
      .boxShadow,
      .boxSizing,
      .clear,
      .columnGap,
      .columnSpan,
      .contain,
      .contentVisibility,
      .counterIncrement, .counterReset, .counterSet,
      .display,
      .flexBasis, .flexDirection, .flexGrow, .flexShrink, .flexWrap,
      .float,
      .floodColor, .floodOpacity,
      .gridAutoColumns, .gridAutoFlow, .gridAutoRows,
      .gridColumnEnd, .gridColumnStart, .gridRowEnd, .gridRowStart,
      .gridTemplateAreas, .gridTemplateColumns, .gridTemplateRows,
      .height,
      .initialLetter,
      .justifyContent, .justifyItems, .justifySelf,
      .left,
      .lightingColor,
      .marginBottom, .marginLeft, .marginRight, .marginTop,
      .maxHeight, .maxLines, .maxWidth, .minHeight, .minWidth,
      .objectPosition,
      .opacity,
      .order,
      .overflowAnchor,
      .overflowX, .overflowY,
      .paddingBottom, .paddingLeft, .paddingRight, .paddingTop,
      .position,
      .right,
      .rowGap,
      .scale,
      .scrollbarWidth,
      .textDecorationColor, .textDecorationLine, .textDecorationStyle,
      .textDecorationThickness,
      .textUnderlineOffset,
      .top,
      .transform,
      .transitionDelay, .transitionDuration, .transitionTimingFunction,
      .whiteSpaceTrim,
      .width,
      .zIndex:
      false
    }
  }
}
