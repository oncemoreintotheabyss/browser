/// The inherited properties that are not about the font: the text color, how
/// text is spaced, wrapped, and aligned, and which way it runs. All of them
/// inherit.
struct TextGroup: Hashable, Sendable {
  var color = AbsoluteColor.black
  var direction = Direction.leftToRight
  var lineHeight = LineHeight.normal
  var listStylePosition = ListStylePosition.outside
  var listStyleType = ListStyleType.disc
  var overflowWrap = OverflowWrap.normal
  var textAlign = TextAlign.start
  var textShadow: [Shadow] = []
  var textWrapMode = TextWrapMode.wrap
  var visibility = Visibility.visible
  var whiteSpaceCollapse = WhiteSpaceCollapse.collapse
  var wordBreak = WordBreak.normal
  var writingMode = WritingMode.horizontalTopToBottom

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    color = try container.value(of: .color, default: color)
    direction = try container.value(of: .direction, default: direction)
    lineHeight = try container.value(of: .lineHeight, default: lineHeight)
    listStylePosition = try container.value(of: .listStylePosition, default: listStylePosition)
    listStyleType = try container.value(of: .listStyleType, default: listStyleType)
    overflowWrap = try container.value(of: .overflowWrap, default: overflowWrap)
    textAlign = try container.value(of: .textAlign, default: textAlign)
    textShadow = try container.value(of: .textShadow, default: textShadow)
    textWrapMode = try container.value(of: .textWrapMode, default: textWrapMode)
    visibility = try container.value(of: .visibility, default: visibility)
    whiteSpaceCollapse = try container.value(of: .whiteSpaceCollapse, default: whiteSpaceCollapse)
    wordBreak = try container.value(of: .wordBreak, default: wordBreak)
    writingMode = try container.value(of: .writingMode, default: writingMode)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(color, as: .color, unless: initial.color)
    try container.encode(direction, as: .direction, unless: initial.direction)
    try container.encode(lineHeight, as: .lineHeight, unless: initial.lineHeight)
    try container.encode(
      listStylePosition,
      as: .listStylePosition,
      unless: initial.listStylePosition
    )
    try container.encode(listStyleType, as: .listStyleType, unless: initial.listStyleType)
    try container.encode(overflowWrap, as: .overflowWrap, unless: initial.overflowWrap)
    try container.encode(textAlign, as: .textAlign, unless: initial.textAlign)
    try container.encode(textShadow, as: .textShadow, unless: initial.textShadow)
    try container.encode(textWrapMode, as: .textWrapMode, unless: initial.textWrapMode)
    try container.encode(visibility, as: .visibility, unless: initial.visibility)
    try container.encode(
      whiteSpaceCollapse,
      as: .whiteSpaceCollapse,
      unless: initial.whiteSpaceCollapse
    )
    try container.encode(wordBreak, as: .wordBreak, unless: initial.wordBreak)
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

  /// `direction`. Initial value: `ltr`.
  public var direction: Direction {
    get { text.value.direction }
    set { text.value.direction = newValue }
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

  /// `overflow-wrap`. Initial value: `normal`.
  public var overflowWrap: OverflowWrap {
    get { text.value.overflowWrap }
    set { text.value.overflowWrap = newValue }
  }

  /// `text-align`. Initial value: `start`.
  public var textAlign: TextAlign {
    get { text.value.textAlign }
    set { text.value.textAlign = newValue }
  }

  /// `text-shadow`, the first shadow on top. Initial value: `none`, an
  /// empty list. Inherited.
  public var textShadow: [Shadow] {
    get { text.value.textShadow }
    set { text.value.textShadow = newValue }
  }

  /// `text-wrap-mode`, half of `white-space`. Initial value: `wrap`.
  public var textWrapMode: TextWrapMode {
    get { text.value.textWrapMode }
    set { text.value.textWrapMode = newValue }
  }

  /// `visibility`. Initial value: `visible`.
  public var visibility: Visibility {
    get { text.value.visibility }
    set { text.value.visibility = newValue }
  }

  /// `white-space-collapse`, half of `white-space`. Initial value:
  /// `collapse`.
  public var whiteSpaceCollapse: WhiteSpaceCollapse {
    get { text.value.whiteSpaceCollapse }
    set { text.value.whiteSpaceCollapse = newValue }
  }

  /// `word-break`. Initial value: `normal`.
  public var wordBreak: WordBreak {
    get { text.value.wordBreak }
    set { text.value.wordBreak = newValue }
  }

  /// `writing-mode`. Initial value: `horizontal-tb`.
  public var writingMode: WritingMode {
    get { text.value.writingMode }
    set { text.value.writingMode = newValue }
  }
}
