/// The properties that say what kind of box an element makes and how it is
/// taken out of, or kept in, normal flow. None of them inherit.
struct BoxGroup: Hashable, Sendable {
  var alignmentBaseline = AlignmentBaseline.baseline
  var baselineShift = BaselineShift.zero
  var baselineSource = BaselineSource.auto
  var boxShadow: [Shadow] = []
  var aspectRatio = AspectRatio.auto
  var boxSizing = BoxSizing.contentBox
  var clear = Clear.none
  var columnSpan = ColumnSpan.none
  var contain = Containment.none
  var contentVisibility = ContentVisibility.visible
  var display = Display.inline
  var float = FloatSide.none
  var initialLetter = InitialLetter.normal
  var maxLines = MaximumLines.none
  var objectFit = ObjectFit.fill
  var objectPosition = BackgroundPosition.center
  var opacity = 1.0
  var overflowClipMarginBottom = OverflowClipMargin.zero
  var overflowClipMarginLeft = OverflowClipMargin.zero
  var overflowClipMarginRight = OverflowClipMargin.zero
  var overflowClipMarginTop = OverflowClipMargin.zero
  var overflowX = Overflow.visible
  var overflowY = Overflow.visible
  var position = Position.static
  var scale = Scale.none
  var tableLayout = TableLayoutMode.auto
  var textOverflow = TextOverflow.clip
  var transform: [TransformFunction] = []
  var transformOrigin = TransformOrigin.center
  var webkitBoxOrient = WebKitBoxOrient.horizontal
  var webkitLineClamp = MaximumLines.none
  var whiteSpaceTrim = WhiteSpaceTrim.none
  var zIndex = ZIndex.auto
  var zoom = 1.0

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    alignmentBaseline = try container.value(of: .alignmentBaseline, default: alignmentBaseline)
    baselineShift = try container.value(of: .baselineShift, default: baselineShift)
    baselineSource = try container.value(of: .baselineSource, default: baselineSource)
    boxShadow = try container.value(of: .boxShadow, default: boxShadow)
    aspectRatio = try container.value(of: .aspectRatio, default: aspectRatio)
    boxSizing = try container.value(of: .boxSizing, default: boxSizing)
    clear = try container.value(of: .clear, default: clear)
    columnSpan = try container.value(of: .columnSpan, default: columnSpan)
    contain = try container.value(of: .contain, default: contain)
    contentVisibility = try container.value(of: .contentVisibility, default: contentVisibility)
    display = try container.value(of: .display, default: display)
    float = try container.value(of: .float, default: float)
    initialLetter = try container.value(of: .initialLetter, default: initialLetter)
    maxLines = try container.value(of: .maxLines, default: maxLines)
    objectFit = try container.value(of: .objectFit, default: objectFit)
    objectPosition = try container.value(of: .objectPosition, default: objectPosition)
    opacity = try container.value(of: .opacity, default: opacity)
    overflowClipMarginBottom = try container.value(
      of: .overflowClipMarginBottom, default: overflowClipMarginBottom)
    overflowClipMarginLeft = try container.value(
      of: .overflowClipMarginLeft, default: overflowClipMarginLeft)
    overflowClipMarginRight = try container.value(
      of: .overflowClipMarginRight, default: overflowClipMarginRight)
    overflowClipMarginTop = try container.value(
      of: .overflowClipMarginTop, default: overflowClipMarginTop)
    overflowX = try container.value(of: .overflowX, default: overflowX)
    overflowY = try container.value(of: .overflowY, default: overflowY)
    position = try container.value(of: .position, default: position)
    scale = try container.value(of: .scale, default: scale)
    tableLayout = try container.value(of: .tableLayout, default: tableLayout)
    textOverflow = try container.value(of: .textOverflow, default: textOverflow)
    transform = try container.value(of: .transform, default: transform)
    transformOrigin = try container.value(of: .transformOrigin, default: transformOrigin)
    webkitBoxOrient = try container.value(of: .webkitBoxOrient, default: webkitBoxOrient)
    webkitLineClamp = try container.value(of: .webkitLineClamp, default: webkitLineClamp)
    whiteSpaceTrim = try container.value(of: .whiteSpaceTrim, default: whiteSpaceTrim)
    zIndex = try container.value(of: .zIndex, default: zIndex)
    zoom = try container.value(of: .zoom, default: zoom)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(
      alignmentBaseline, as: .alignmentBaseline, unless: initial.alignmentBaseline)
    try container.encode(baselineShift, as: .baselineShift, unless: initial.baselineShift)
    try container.encode(baselineSource, as: .baselineSource, unless: initial.baselineSource)
    try container.encode(boxShadow, as: .boxShadow, unless: initial.boxShadow)
    try container.encode(aspectRatio, as: .aspectRatio, unless: initial.aspectRatio)
    try container.encode(boxSizing, as: .boxSizing, unless: initial.boxSizing)
    try container.encode(clear, as: .clear, unless: initial.clear)
    try container.encode(columnSpan, as: .columnSpan, unless: initial.columnSpan)
    try container.encode(contain, as: .contain, unless: initial.contain)
    try container.encode(
      contentVisibility, as: .contentVisibility, unless: initial.contentVisibility)
    try container.encode(display, as: .display, unless: initial.display)
    try container.encode(float, as: .float, unless: initial.float)
    try container.encode(initialLetter, as: .initialLetter, unless: initial.initialLetter)
    try container.encode(maxLines, as: .maxLines, unless: initial.maxLines)
    try container.encode(objectFit, as: .objectFit, unless: initial.objectFit)
    try container.encode(objectPosition, as: .objectPosition, unless: initial.objectPosition)
    try container.encode(opacity, as: .opacity, unless: initial.opacity)
    try container.encode(
      overflowClipMarginBottom, as: .overflowClipMarginBottom,
      unless: initial.overflowClipMarginBottom)
    try container.encode(
      overflowClipMarginLeft, as: .overflowClipMarginLeft,
      unless: initial.overflowClipMarginLeft)
    try container.encode(
      overflowClipMarginRight, as: .overflowClipMarginRight,
      unless: initial.overflowClipMarginRight)
    try container.encode(
      overflowClipMarginTop, as: .overflowClipMarginTop,
      unless: initial.overflowClipMarginTop)
    try container.encode(overflowX, as: .overflowX, unless: initial.overflowX)
    try container.encode(overflowY, as: .overflowY, unless: initial.overflowY)
    try container.encode(position, as: .position, unless: initial.position)
    try container.encode(scale, as: .scale, unless: initial.scale)
    try container.encode(tableLayout, as: .tableLayout, unless: initial.tableLayout)
    try container.encode(textOverflow, as: .textOverflow, unless: initial.textOverflow)
    try container.encode(transform, as: .transform, unless: initial.transform)
    try container.encode(transformOrigin, as: .transformOrigin, unless: initial.transformOrigin)
    try container.encode(
      webkitBoxOrient, as: .webkitBoxOrient, unless: initial.webkitBoxOrient)
    try container.encode(
      webkitLineClamp, as: .webkitLineClamp, unless: initial.webkitLineClamp)
    try container.encode(whiteSpaceTrim, as: .whiteSpaceTrim, unless: initial.whiteSpaceTrim)
    try container.encode(zIndex, as: .zIndex, unless: initial.zIndex)
    try container.encode(zoom, as: .zoom, unless: initial.zoom)
  }
}

extension ComputedStyle {
  /// `alignment-baseline`, a longhand of `vertical-align`. Initial value:
  /// `baseline`.
  public var alignmentBaseline: AlignmentBaseline {
    get { box.value.alignmentBaseline }
    set { box.value.alignmentBaseline = newValue }
  }

  /// `baseline-shift`, a longhand of `vertical-align`. Initial value: `0`.
  public var baselineShift: BaselineShift {
    get { box.value.baselineShift }
    set { box.value.baselineShift = newValue }
  }

  /// `baseline-source`, a longhand of `vertical-align`. Initial value:
  /// `auto`.
  public var baselineSource: BaselineSource {
    get { box.value.baselineSource }
    set { box.value.baselineSource = newValue }
  }

  /// `box-shadow`, the first shadow on top. Initial value: `none`, an
  /// empty list.
  public var boxShadow: [Shadow] {
    get { box.value.boxShadow }
    set { box.value.boxShadow = newValue }
  }

  /// `aspect-ratio`. Initial value: `auto`.
  public var aspectRatio: AspectRatio {
    get { box.value.aspectRatio }
    set { box.value.aspectRatio = newValue }
  }

  /// `box-sizing`. Initial value: `content-box`.
  public var boxSizing: BoxSizing {
    get { box.value.boxSizing }
    set { box.value.boxSizing = newValue }
  }

  /// `clear`. Initial value: `none`.
  public var clear: Clear {
    get { box.value.clear }
    set { box.value.clear = newValue }
  }

  /// `column-span`. Initial value: `none`. Nothing lays out columns yet.
  public var columnSpan: ColumnSpan {
    get { box.value.columnSpan }
    set { box.value.columnSpan = newValue }
  }

  /// `contain`. Initial value: `none`.
  public var contain: Containment {
    get { box.value.contain }
    set { box.value.contain = newValue }
  }

  /// `content-visibility`. Initial value: `visible`. Nothing skips an
  /// element's contents yet.
  public var contentVisibility: ContentVisibility {
    get { box.value.contentVisibility }
    set { box.value.contentVisibility = newValue }
  }

  /// `display`. Initial value: `inline`.
  public var display: Display {
    get { box.value.display }
    set { box.value.display = newValue }
  }

  /// `float`. Initial value: `none`.
  public var float: FloatSide {
    get { box.value.float }
    set { box.value.float = newValue }
  }

  /// `initial-letter`. Initial value: `normal`. Nothing lays out initial
  /// letters yet.
  public var initialLetter: InitialLetter {
    get { box.value.initialLetter }
    set { box.value.initialLetter = newValue }
  }

  /// `max-lines`. Initial value: `none`. Nothing fragments yet.
  public var maxLines: MaximumLines {
    get { box.value.maxLines }
    set { box.value.maxLines = newValue }
  }

  /// `object-fit`. Initial value: `fill`.
  public var objectFit: ObjectFit {
    get { box.value.objectFit }
    set { box.value.objectFit = newValue }
  }

  /// `object-position`. Initial value: `50% 50%`. Where a replaced
  /// element's content sits in its box, resolved as a background layer's
  /// position is.
  public var objectPosition: BackgroundPosition {
    get { box.value.objectPosition }
    set { box.value.objectPosition = newValue }
  }

  /// `opacity`, from 0 to 1. Initial value: 1.
  public var opacity: Double {
    get { box.value.opacity }
    set { box.value.opacity = newValue }
  }

  /// `overflow-x`. Initial value: `visible`.
  public var overflowX: Overflow {
    get { box.value.overflowX }
    set { box.value.overflowX = newValue }
  }

  /// `overflow-y`. Initial value: `visible`.
  public var overflowY: Overflow {
    get { box.value.overflowY }
    set { box.value.overflowY = newValue }
  }

  /// `position`. Initial value: `static`.
  public var position: Position {
    get { box.value.position }
    set { box.value.position = newValue }
  }

  /// `scale`. Initial value: `none`.
  public var scale: Scale {
    get { box.value.scale }
    set { box.value.scale = newValue }
  }

  /// `table-layout`, how a table's columns get their widths. Initial value:
  /// `auto`.
  public var tableLayout: TableLayoutMode {
    get { box.value.tableLayout }
    set { box.value.tableLayout = newValue }
  }

  /// `text-overflow`. Initial value: `clip`.
  public var textOverflow: TextOverflow {
    get { box.value.textOverflow }
    set { box.value.textOverflow = newValue }
  }

  /// `-webkit-box-orient`. Initial value: `horizontal`.
  public var webkitBoxOrient: WebKitBoxOrient {
    get { box.value.webkitBoxOrient }
    set { box.value.webkitBoxOrient = newValue }
  }

  /// `-webkit-line-clamp`. Initial value: `none`. ``lineClamp`` says whether
  /// it takes effect.
  public var webkitLineClamp: MaximumLines {
    get { box.value.webkitLineClamp }
    set { box.value.webkitLineClamp = newValue }
  }

  /// `transform`, its functions in the order written, the first applying
  /// last to a point. Initial value: `none`, an empty list.
  public var transform: [TransformFunction] {
    get { box.value.transform }
    set { box.value.transform = newValue }
  }

  /// `transform-origin`. Initial value: `50% 50%`.
  public var transformOrigin: TransformOrigin {
    get { box.value.transformOrigin }
    set { box.value.transformOrigin = newValue }
  }

  /// `white-space-trim`, the third longhand of `white-space`. Initial value: `none`. Nothing
  /// trims white space yet.
  public var whiteSpaceTrim: WhiteSpaceTrim {
    get { box.value.whiteSpaceTrim }
    set { box.value.whiteSpaceTrim = newValue }
  }

  /// `z-index`. Initial value: `auto`.
  public var zIndex: ZIndex {
    get { box.value.zIndex }
    set { box.value.zIndex = newValue }
  }

  /// `zoom`, the factor the element's lengths and its descendants' are
  /// scaled by (CSS Viewport 1), a percentage already a number and 0 and
  /// `normal` already 1. Initial value: 1. Not inherited: the effective
  /// zoom is the product down the tree, which ``StyledTree/zoomed()``
  /// applies.
  public var zoom: Double {
    get { box.value.zoom }
    set { box.value.zoom = newValue }
  }
}
