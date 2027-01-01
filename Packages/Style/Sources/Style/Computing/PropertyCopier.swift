import StyleOutput

/// Copies one property's computed value from one style to another, for
/// `inherit` (from the parent) and `initial` (from the initial style).
///
/// A value is only written when it differs, so a style that ends up equal
/// to its parent in a group keeps sharing the parent's storage for it.
enum PropertyCopier {
  static func copy(
    _ property: StyleProperty, from source: ComputedStyle, to target: inout ComputedStyle
  ) {
    table[property]?(source, &target)
  }

  private typealias Copy = @Sendable (ComputedStyle, inout ComputedStyle) -> Void

  private static func copier<Value: Equatable & SendableMetatype>(
    _ keyPath: WritableKeyPath<ComputedStyle, Value> & Sendable
  ) -> Copy {
    { source, target in target.update(keyPath, to: source[keyPath: keyPath]) }
  }

  /// One entry per property, in alphabetical order.
  private static let table: [StyleProperty: Copy] = [
    .alignmentBaseline: copier(\.alignmentBaseline),
    .animationDelay: copier(\.animationDelay),
    .animationDuration: copier(\.animationDuration),
    .animationTimingFunction: copier(\.animationTimingFunction),
    .backgroundAttachment: copier(\.backgroundAttachment),
    .backgroundClip: copier(\.backgroundClip),
    .backgroundColor: copier(\.backgroundColor),
    .backgroundImage: copier(\.backgroundImage),
    .backgroundOrigin: copier(\.backgroundOrigin),
    .backgroundPositionX: copier(\.backgroundPositionX),
    .backgroundPositionY: copier(\.backgroundPositionY),
    .backgroundRepeat: copier(\.backgroundRepeat),
    .backgroundSize: copier(\.backgroundSize),
    .baselineShift: copier(\.baselineShift),
    .baselineSource: copier(\.baselineSource),
    .borderBottomColor: copier(\.borderBottomColor),
    .borderBottomLeftRadius: copier(\.borderBottomLeftRadius),
    .borderBottomRightRadius: copier(\.borderBottomRightRadius),
    .borderBottomStyle: copier(\.borderBottomStyle),
    .borderBottomWidth: copier(\.borderBottomWidth),
    .borderLeftColor: copier(\.borderLeftColor),
    .borderLeftStyle: copier(\.borderLeftStyle),
    .borderLeftWidth: copier(\.borderLeftWidth),
    .borderRightColor: copier(\.borderRightColor),
    .borderRightStyle: copier(\.borderRightStyle),
    .borderRightWidth: copier(\.borderRightWidth),
    .borderTopColor: copier(\.borderTopColor),
    .borderTopLeftRadius: copier(\.borderTopLeftRadius),
    .borderTopRightRadius: copier(\.borderTopRightRadius),
    .borderTopStyle: copier(\.borderTopStyle),
    .borderTopWidth: copier(\.borderTopWidth),
    .bottom: copier(\.bottom),
    .boxShadow: copier(\.boxShadow),
    .boxSizing: copier(\.boxSizing),
    .clear: copier(\.clear),
    .columnSpan: copier(\.columnSpan),
    .contain: copier(\.contain),
    .contentVisibility: copier(\.contentVisibility),
    .counterIncrement: copier(\.counterIncrement),
    .counterReset: copier(\.counterReset),
    .counterSet: copier(\.counterSet),
    .color: copier(\.color),
    .colorInterpolationFilters: copier(\.colorInterpolationFilters),
    .direction: copier(\.direction),
    .display: copier(\.display),
    .dominantBaseline: copier(\.dominantBaseline),
    .float: copier(\.float),
    .floodColor: copier(\.floodColor),
    .floodOpacity: copier(\.floodOpacity),
    .fontFamily: copier(\.fontFamily),
    .fontFeatureSettings: copier(\.fontFeatureSettings),
    .fontSize: copier(\.fontSize),
    .fontStretch: copier(\.fontStretch),
    .fontStyle: copier(\.fontStyle),
    .fontVariantCaps: copier(\.fontVariantCaps),
    .fontVariantEastAsian: copier(\.fontVariantEastAsian),
    .fontVariantEmoji: copier(\.fontVariantEmoji),
    .fontVariantLigatures: copier(\.fontVariantLigatures),
    .fontVariantNumeric: copier(\.fontVariantNumeric),
    .fontVariantPosition: copier(\.fontVariantPosition),
    .fontWeight: copier(\.fontWeight),
    .height: copier(\.height),
    .hyphenateLimitChars: copier(\.hyphenateLimitChars),
    .hyphenateLimitLines: copier(\.hyphenateLimitLines),
    .initialLetter: copier(\.initialLetter),
    .left: copier(\.left),
    .lightingColor: copier(\.lightingColor),
    .lineHeight: copier(\.lineHeight),
    .listStylePosition: copier(\.listStylePosition),
    .listStyleType: copier(\.listStyleType),
    .marginBottom: copier(\.marginBottom),
    .marginLeft: copier(\.marginLeft),
    .marginRight: copier(\.marginRight),
    .marginTop: copier(\.marginTop),
    .mathDepth: copier(\.mathDepth),
    .mathShift: copier(\.mathShift),
    .mathStyle: copier(\.mathStyle),
    .maxHeight: copier(\.maxHeight),
    .maxLines: copier(\.maxLines),
    .maxWidth: copier(\.maxWidth),
    .minHeight: copier(\.minHeight),
    .minWidth: copier(\.minWidth),
    .objectPosition: copier(\.objectPosition),
    .offsetAnchor: copier(\.offsetAnchor),
    .offsetDistance: copier(\.offsetDistance),
    .offsetPath: copier(\.offsetPath),
    .offsetPosition: copier(\.offsetPosition),
    .offsetRotate: copier(\.offsetRotate),
    .opacity: copier(\.opacity),
    .orphans: copier(\.orphans),
    .overflowAnchor: copier(\.overflowAnchor),
    .overflowWrap: copier(\.overflowWrap),
    .overflowX: copier(\.overflowX),
    .overflowY: copier(\.overflowY),
    .overscrollBehaviorX: copier(\.overscrollBehaviorX),
    .overscrollBehaviorY: copier(\.overscrollBehaviorY),
    .overscrollContainerType: copier(\.overscrollContainerType),
    .paddingBottom: copier(\.paddingBottom),
    .paddingLeft: copier(\.paddingLeft),
    .paddingRight: copier(\.paddingRight),
    .paddingTop: copier(\.paddingTop),
    .position: copier(\.position),
    .right: copier(\.right),
    .scale: copier(\.scale),
    .scrollInitialTarget: copier(\.scrollInitialTarget),
    .scrollMarginBottom: copier(\.scrollMarginBottom),
    .scrollMarginLeft: copier(\.scrollMarginLeft),
    .scrollMarginRight: copier(\.scrollMarginRight),
    .scrollMarginTop: copier(\.scrollMarginTop),
    .scrollPaddingBottom: copier(\.scrollPaddingBottom),
    .scrollPaddingLeft: copier(\.scrollPaddingLeft),
    .scrollPaddingRight: copier(\.scrollPaddingRight),
    .scrollPaddingTop: copier(\.scrollPaddingTop),
    .scrollSnapAlign: copier(\.scrollSnapAlign),
    .scrollSnapStop: copier(\.scrollSnapStop),
    .scrollSnapType: copier(\.scrollSnapType),
    .scrollbarColor: copier(\.scrollbarColor),
    .scrollbarWidth: copier(\.scrollbarWidth),
    .textAlign: copier(\.textAlign),
    .textCombineUpright: copier(\.textCombineUpright),
    .textDecorationColor: copier(\.textDecorationColor),
    .textDecorationLine: copier(\.textDecorationLine),
    .textDecorationStyle: copier(\.textDecorationStyle),
    .textDecorationThickness: copier(\.textDecorationThickness),
    .textShadow: copier(\.textShadow),
    .textSizeAdjust: copier(\.textSizeAdjust),
    .textTransform: copier(\.textTransform),
    .textUnderlineOffset: copier(\.textUnderlineOffset),
    .textWrapMode: copier(\.textWrapMode),
    .textWrapStyle: copier(\.textWrapStyle),
    .top: copier(\.top),
    .transform: copier(\.transform),
    .transitionDelay: copier(\.transitionDelay),
    .transitionDuration: copier(\.transitionDuration),
    .transitionTimingFunction: copier(\.transitionTimingFunction),
    .visibility: copier(\.visibility),
    .webkitTextFillColor: copier(\.webkitTextFillColor),
    .whiteSpaceCollapse: copier(\.whiteSpaceCollapse),
    .whiteSpaceTrim: copier(\.whiteSpaceTrim),
    .widows: copier(\.widows),
    .width: copier(\.width),
    .wordBreak: copier(\.wordBreak),
    .writingMode: copier(\.writingMode),
    .zIndex: copier(\.zIndex),
    .zoom: copier(\.zoom),
  ]
}

extension ComputedStyle {
  /// Sets a property only when the value differs, so that groups stay
  /// shared with other styles when nothing changes.
  mutating func update<Value: Equatable>(_ keyPath: WritableKeyPath<Self, Value>, to value: Value) {
    if self[keyPath: keyPath] != value {
      self[keyPath: keyPath] = value
    }
  }
}
