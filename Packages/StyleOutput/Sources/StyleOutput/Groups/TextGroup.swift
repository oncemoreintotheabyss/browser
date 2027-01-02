/// The inherited properties that are not about the font: the text color, how
/// text is spaced, wrapped, and aligned, which way it runs, and how its
/// lines may be split across fragments. All of them inherit.
struct TextGroup: Hashable, Sendable {
  var color = AbsoluteColor.black
  var colorInterpolationFilters = ColorInterpolationFilters.linearRGB
  var direction = Direction.leftToRight
  var dominantBaseline = DominantBaseline.auto
  var hyphenateLimitChars = HyphenationCharacterLimits.auto
  var hyphenateLimitLines = HyphenationLineLimit.noLimit
  var letterSpacing = 0.0
  var lineBreak = LineBreak.auto
  var lineHeight = LineHeight.normal
  var listStylePosition = ListStylePosition.outside
  var listStyleType = ListStyleType.disc
  var orphans = 2
  var overflowWrap = OverflowWrap.normal
  var scrollbarColor = ScrollbarColor.auto
  var tabSize = TabSize.number(8)
  var textAlign = TextAlign.start
  var textAlignLast = TextAlignLast.auto
  var textCombineUpright = TextCombineUpright.none
  var textIndent = TextIndent.zero
  var textJustify = TextJustify.auto
  var textShadow: [Shadow] = []
  var textSizeAdjust = TextSizeAdjust.auto
  var textTransform = TextTransform.none
  var textWrapMode = TextWrapMode.wrap
  var textWrapStyle = TextWrapStyle.auto
  var visibility = Visibility.visible
  var webkitTextFillColor = StyleColor.currentColor
  var whiteSpaceCollapse = WhiteSpaceCollapse.collapse
  var widows = 2
  var wordBreak = WordBreak.normal
  var wordSpacing = 0.0
  var writingMode = WritingMode.horizontalTopToBottom

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    color = try container.value(of: .color, default: color)
    colorInterpolationFilters = try container.value(
      of: .colorInterpolationFilters, default: colorInterpolationFilters)
    direction = try container.value(of: .direction, default: direction)
    dominantBaseline = try container.value(of: .dominantBaseline, default: dominantBaseline)
    hyphenateLimitChars = try container.value(
      of: .hyphenateLimitChars, default: hyphenateLimitChars)
    hyphenateLimitLines = try container.value(
      of: .hyphenateLimitLines, default: hyphenateLimitLines)
    letterSpacing = try container.value(of: .letterSpacing, default: letterSpacing)
    lineBreak = try container.value(of: .lineBreak, default: lineBreak)
    lineHeight = try container.value(of: .lineHeight, default: lineHeight)
    listStylePosition = try container.value(of: .listStylePosition, default: listStylePosition)
    listStyleType = try container.value(of: .listStyleType, default: listStyleType)
    orphans = try container.value(of: .orphans, default: orphans)
    overflowWrap = try container.value(of: .overflowWrap, default: overflowWrap)
    scrollbarColor = try container.value(of: .scrollbarColor, default: scrollbarColor)
    tabSize = try container.value(of: .tabSize, default: tabSize)
    textAlign = try container.value(of: .textAlign, default: textAlign)
    textAlignLast = try container.value(of: .textAlignLast, default: textAlignLast)
    textCombineUpright = try container.value(
      of: .textCombineUpright, default: textCombineUpright)
    textIndent = try container.value(of: .textIndent, default: textIndent)
    textJustify = try container.value(of: .textJustify, default: textJustify)
    textShadow = try container.value(of: .textShadow, default: textShadow)
    textSizeAdjust = try container.value(of: .textSizeAdjust, default: textSizeAdjust)
    textTransform = try container.value(of: .textTransform, default: textTransform)
    textWrapMode = try container.value(of: .textWrapMode, default: textWrapMode)
    textWrapStyle = try container.value(of: .textWrapStyle, default: textWrapStyle)
    visibility = try container.value(of: .visibility, default: visibility)
    webkitTextFillColor = try container.value(
      of: .webkitTextFillColor, default: webkitTextFillColor)
    whiteSpaceCollapse = try container.value(of: .whiteSpaceCollapse, default: whiteSpaceCollapse)
    widows = try container.value(of: .widows, default: widows)
    wordBreak = try container.value(of: .wordBreak, default: wordBreak)
    wordSpacing = try container.value(of: .wordSpacing, default: wordSpacing)
    writingMode = try container.value(of: .writingMode, default: writingMode)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(color, as: .color, unless: initial.color)
    try container.encode(
      colorInterpolationFilters,
      as: .colorInterpolationFilters,
      unless: initial.colorInterpolationFilters
    )
    try container.encode(direction, as: .direction, unless: initial.direction)
    try container.encode(dominantBaseline, as: .dominantBaseline, unless: initial.dominantBaseline)
    try container.encode(
      hyphenateLimitChars, as: .hyphenateLimitChars, unless: initial.hyphenateLimitChars)
    try container.encode(
      hyphenateLimitLines, as: .hyphenateLimitLines, unless: initial.hyphenateLimitLines)
    try container.encode(letterSpacing, as: .letterSpacing, unless: initial.letterSpacing)
    try container.encode(lineBreak, as: .lineBreak, unless: initial.lineBreak)
    try container.encode(lineHeight, as: .lineHeight, unless: initial.lineHeight)
    try container.encode(
      listStylePosition,
      as: .listStylePosition,
      unless: initial.listStylePosition
    )
    try container.encode(listStyleType, as: .listStyleType, unless: initial.listStyleType)
    try container.encode(orphans, as: .orphans, unless: initial.orphans)
    try container.encode(overflowWrap, as: .overflowWrap, unless: initial.overflowWrap)
    try container.encode(scrollbarColor, as: .scrollbarColor, unless: initial.scrollbarColor)
    try container.encode(tabSize, as: .tabSize, unless: initial.tabSize)
    try container.encode(textAlign, as: .textAlign, unless: initial.textAlign)
    try container.encode(textAlignLast, as: .textAlignLast, unless: initial.textAlignLast)
    try container.encode(
      textCombineUpright, as: .textCombineUpright, unless: initial.textCombineUpright)
    try container.encode(textIndent, as: .textIndent, unless: initial.textIndent)
    try container.encode(textJustify, as: .textJustify, unless: initial.textJustify)
    try container.encode(textShadow, as: .textShadow, unless: initial.textShadow)
    try container.encode(textSizeAdjust, as: .textSizeAdjust, unless: initial.textSizeAdjust)
    try container.encode(textTransform, as: .textTransform, unless: initial.textTransform)
    try container.encode(textWrapMode, as: .textWrapMode, unless: initial.textWrapMode)
    try container.encode(textWrapStyle, as: .textWrapStyle, unless: initial.textWrapStyle)
    try container.encode(visibility, as: .visibility, unless: initial.visibility)
    try container.encode(
      webkitTextFillColor, as: .webkitTextFillColor, unless: initial.webkitTextFillColor)
    try container.encode(
      whiteSpaceCollapse,
      as: .whiteSpaceCollapse,
      unless: initial.whiteSpaceCollapse
    )
    try container.encode(widows, as: .widows, unless: initial.widows)
    try container.encode(wordBreak, as: .wordBreak, unless: initial.wordBreak)
    try container.encode(wordSpacing, as: .wordSpacing, unless: initial.wordSpacing)
    try container.encode(writingMode, as: .writingMode, unless: initial.writingMode)
  }
}

extension ComputedStyle {
  /// `color`. Never `currentcolor`: on this property that keyword computes
  /// to the parent's color. CSS leaves the initial value to the browser
  /// (`CanvasText`); here it is opaque black.
  public var color: AbsoluteColor {
    get { text.value.color }
    set { text.value.color = newValue }
  }

  /// `color-interpolation-filters`, the color space filter primitives work
  /// in (Filter Effects 1). Initial value: `linearRGB`.
  public var colorInterpolationFilters: ColorInterpolationFilters {
    get { text.value.colorInterpolationFilters }
    set { text.value.colorInterpolationFilters = newValue }
  }

  /// `direction`. Initial value: `ltr`.
  public var direction: Direction {
    get { text.value.direction }
    set { text.value.direction = newValue }
  }

  /// `dominant-baseline`. Initial value: `auto`.
  public var dominantBaseline: DominantBaseline {
    get { text.value.dominantBaseline }
    set { text.value.dominantBaseline = newValue }
  }

  /// `hyphenate-limit-chars`. Initial value: `auto`. Nothing hyphenates
  /// yet.
  public var hyphenateLimitChars: HyphenationCharacterLimits {
    get { text.value.hyphenateLimitChars }
    set { text.value.hyphenateLimitChars = newValue }
  }

  /// `hyphenate-limit-lines`. Initial value: `no-limit`. Nothing
  /// hyphenates yet.
  public var hyphenateLimitLines: HyphenationLineLimit {
    get { text.value.hyphenateLimitLines }
    set { text.value.hyphenateLimitLines = newValue }
  }

  /// `letter-spacing` in CSS pixels: `normal` is 0, and a percentage is
  /// already a length, of the font size (CSS Text 4, section 8.2).
  /// Initial value: `normal`.
  public var letterSpacing: Double {
    get { text.value.letterSpacing }
    set { text.value.letterSpacing = newValue }
  }

  /// `line-break`. Initial value: `auto`.
  public var lineBreak: LineBreak {
    get { text.value.lineBreak }
    set { text.value.lineBreak = newValue }
  }

  /// `line-height`. Initial value: `normal`.
  public var lineHeight: LineHeight {
    get { text.value.lineHeight }
    set { text.value.lineHeight = newValue }
  }

  /// `list-style-position`. Initial value: `outside`.
  public var listStylePosition: ListStylePosition {
    get { text.value.listStylePosition }
    set { text.value.listStylePosition = newValue }
  }

  /// `list-style-type`. Initial value: `disc`.
  public var listStyleType: ListStyleType {
    get { text.value.listStyleType }
    set { text.value.listStyleType = newValue }
  }

  /// `orphans`, the fewest lines of a block left before a fragmentation
  /// break, at least 1. Initial value: 2. Nothing fragments yet.
  public var orphans: Int {
    get { text.value.orphans }
    set { text.value.orphans = newValue }
  }

  /// `overflow-wrap`. Initial value: `normal`.
  public var overflowWrap: OverflowWrap {
    get { text.value.overflowWrap }
    set { text.value.overflowWrap = newValue }
  }

  /// `scrollbar-color`, the colors of the box's scrollbars (CSS Scrollbars
  /// Styling 1). Initial value: `auto`. Inherited, so it lives with the
  /// text properties. Nothing draws scrollbars from it yet.
  public var scrollbarColor: ScrollbarColor {
    get { text.value.scrollbarColor }
    set { text.value.scrollbarColor = newValue }
  }

  /// `text-indent`. Initial value: `0`.
  public var textIndent: TextIndent {
    get { text.value.textIndent }
    set { text.value.textIndent = newValue }
  }

  /// `text-justify`. Initial value: `auto`.
  public var textJustify: TextJustify {
    get { text.value.textJustify }
    set { text.value.textJustify = newValue }
  }

  /// `tab-size`. Initial value: 8.
  public var tabSize: TabSize {
    get { text.value.tabSize }
    set { text.value.tabSize = newValue }
  }

  /// `text-align`. Initial value: `start`.
  public var textAlign: TextAlign {
    get { text.value.textAlign }
    set { text.value.textAlign = newValue }
  }

  /// `text-align-last`. Initial value: `auto`.
  public var textAlignLast: TextAlignLast {
    get { text.value.textAlignLast }
    set { text.value.textAlignLast = newValue }
  }

  /// `text-combine-upright`. Initial value: `none`. Nothing lays out
  /// vertical text yet.
  public var textCombineUpright: TextCombineUpright {
    get { text.value.textCombineUpright }
    set { text.value.textCombineUpright = newValue }
  }

  /// `text-shadow`, the first shadow on top. Initial value: `none`, an
  /// empty list. Inherited.
  public var textShadow: [Shadow] {
    get { text.value.textShadow }
    set { text.value.textShadow = newValue }
  }

  /// `text-size-adjust`, how much text may be inflated (CSS Mobile Text
  /// Size Adjustment 1). Initial value: `auto`. Nothing inflates text yet.
  public var textSizeAdjust: TextSizeAdjust {
    get { text.value.textSizeAdjust }
    set { text.value.textSizeAdjust = newValue }
  }

  /// `text-transform`, how the text shown differs from the document's.
  /// Initial value: `none`.
  public var textTransform: TextTransform {
    get { text.value.textTransform }
    set { text.value.textTransform = newValue }
  }

  /// `text-wrap-mode`, half of `white-space`. Initial value: `wrap`.
  public var textWrapMode: TextWrapMode {
    get { text.value.textWrapMode }
    set { text.value.textWrapMode = newValue }
  }

  /// `text-wrap-style`, the other half of `text-wrap`. Initial value: `auto`. Nothing
  /// balances lines yet.
  public var textWrapStyle: TextWrapStyle {
    get { text.value.textWrapStyle }
    set { text.value.textWrapStyle = newValue }
  }

  /// `visibility`. Initial value: `visible`.
  public var visibility: Visibility {
    get { text.value.visibility }
    set { text.value.visibility = newValue }
  }

  /// `-webkit-text-fill-color`, the color glyphs are filled with (Compat).
  /// Initial value: `currentcolor`, which inherits as the keyword. Nothing paints by it yet.
  public var webkitTextFillColor: StyleColor {
    get { text.value.webkitTextFillColor }
    set { text.value.webkitTextFillColor = newValue }
  }

  /// `white-space-collapse`, half of `white-space`. Initial value:
  /// `collapse`.
  public var whiteSpaceCollapse: WhiteSpaceCollapse {
    get { text.value.whiteSpaceCollapse }
    set { text.value.whiteSpaceCollapse = newValue }
  }

  /// `widows`, the fewest lines of a block left after a fragmentation
  /// break, at least 1. Initial value: 2. Nothing fragments yet.
  public var widows: Int {
    get { text.value.widows }
    set { text.value.widows = newValue }
  }

  /// `word-break`. Initial value: `normal`.
  public var wordBreak: WordBreak {
    get { text.value.wordBreak }
    set { text.value.wordBreak = newValue }
  }

  /// `word-spacing` in CSS pixels, added to each word separator: `normal`
  /// is 0, and a percentage is already a length, of the font size (CSS
  /// Text 4, section 8.1). Initial value: `normal`.
  public var wordSpacing: Double {
    get { text.value.wordSpacing }
    set { text.value.wordSpacing = newValue }
  }

  /// `writing-mode`. Initial value: `horizontal-tb`.
  public var writingMode: WritingMode {
    get { text.value.writingMode }
    set { text.value.writingMode = newValue }
  }
}
