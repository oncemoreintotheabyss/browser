/// The computed values of every property of one element.
///
/// [CSS Cascading and Inheritance 4, section 4.4](https://drafts.csswg.org/css-cascade-4/#computed)
///
/// "Computed" is the stage of the cascade that needs no layout: relative
/// lengths (`em`, `rem`, `vw`) are absolute CSS pixels, keywords like
/// `bolder` and `medium` are numbers, and `inherit`, `initial`, and `unset`
/// are gone. What only layout can resolve stays as written: percentages,
/// `auto`, and `line-height` given as a number.
///
/// Each property is a typed member named after the CSS property in
/// lowerCamelCase (`margin-top` is ``marginTop``); ``StyleProperty`` lists
/// them all and says which inherit. A new `ComputedStyle()` has every
/// property at its initial value.
///
/// The members live in the files of `Groups/`, one file per group of
/// properties that are stored together. Copies of a style share each group
/// until one of them changes it, so a style is a few pointers however many
/// properties it grows to have. The grouping is not part of the contract.
public struct ComputedStyle: Sendable, Hashable {
  /// The style with every property at its initial value.
  public static let initial = Self()

  private static let initialBackground = Shared(BackgroundGroup())
  private static let initialBorder = Shared(BorderGroup())
  private static let initialBox = Shared(BoxGroup())
  private static let initialCounters = Shared(CounterGroup())
  private static let initialFilter = Shared(FilterGroup())
  private static let initialFlex = Shared(FlexGroup())
  private static let initialDecoration = Shared(DecorationGroup())
  private static let initialFont = Shared(FontGroup())
  private static let initialGrid = Shared(GridGroup())
  private static let initialMotion = Shared(MotionGroup())
  private static let initialScroll = Shared(ScrollGroup())
  private static let initialSize = Shared(SizeGroup())
  private static let initialSnap = Shared(SnapGroup())
  private static let initialSpacing = Shared(SpacingGroup())
  private static let initialTable = Shared(TableGroup())
  private static let initialText = Shared(TextGroup())
  private static let initialTiming = Shared(TimingGroup())

  var background: Shared<BackgroundGroup>
  var border: Shared<BorderGroup>
  var box: Shared<BoxGroup>
  var counters: Shared<CounterGroup>
  var filter: Shared<FilterGroup>
  var flex: Shared<FlexGroup>
  var decoration: Shared<DecorationGroup>
  var font: Shared<FontGroup>
  var grid: Shared<GridGroup>
  var motion: Shared<MotionGroup>
  var scroll: Shared<ScrollGroup>
  var size: Shared<SizeGroup>
  var snap: Shared<SnapGroup>
  var spacing: Shared<SpacingGroup>
  var table: Shared<TableGroup>
  var text: Shared<TextGroup>
  var timing: Shared<TimingGroup>

  /// Creates a style with every property at its initial value.
  public init() {
    background = Self.initialBackground
    border = Self.initialBorder
    box = Self.initialBox
    counters = Self.initialCounters
    filter = Self.initialFilter
    flex = Self.initialFlex
    decoration = Self.initialDecoration
    font = Self.initialFont
    grid = Self.initialGrid
    motion = Self.initialMotion
    scroll = Self.initialScroll
    size = Self.initialSize
    snap = Self.initialSnap
    spacing = Self.initialSpacing
    table = Self.initialTable
    text = Self.initialText
    timing = Self.initialTiming
  }

  /// Creates the style an element has before any declaration applies to it:
  /// each inherited property has the parent's value and every other property
  /// has its initial value.
  ///
  /// [CSS Cascading and Inheritance 4, section 7](https://drafts.csswg.org/css-cascade-4/#defaulting)
  ///
  /// This is also the style of an anonymous box inside `parent`
  /// ([CSS 2, section 9.2.1.1](https://drafts.csswg.org/css2/#anonymous-block-level)).
  public init(inheritingFrom parent: ComputedStyle) {
    self.init()
    font = parent.font
    table = parent.table
    text = parent.text
  }

  /// A group read from JSON, pointing at the shared initial group when it
  /// has nothing but initial values.
  static func shared<Group>(_ group: Group, orInitial initial: Shared<Group>) -> Shared<Group> {
    group == initial.value ? initial : Shared(group)
  }
}

extension ComputedStyle: Codable {
  /// Reads an object keyed by CSS property name. A property the object does
  /// not have gets its initial value; a key that is not a property this
  /// package knows is an error, so that a misspelling cannot pass unseen.
  public init(from decoder: any Decoder) throws {
    try UnknownKeys.reject(in: decoder) { StyleProperty(rawValue: $0) != nil }
    let container = try decoder.container(keyedBy: StyleProperty.self)
    background = Self.shared(
      try BackgroundGroup(from: container), orInitial: Self.initialBackground)
    border = Self.shared(try BorderGroup(from: container), orInitial: Self.initialBorder)
    box = Self.shared(try BoxGroup(from: container), orInitial: Self.initialBox)
    counters = Self.shared(try CounterGroup(from: container), orInitial: Self.initialCounters)
    filter = Self.shared(try FilterGroup(from: container), orInitial: Self.initialFilter)
    flex = Self.shared(try FlexGroup(from: container), orInitial: Self.initialFlex)
    decoration = Self.shared(
      try DecorationGroup(from: container), orInitial: Self.initialDecoration)
    font = Self.shared(try FontGroup(from: container), orInitial: Self.initialFont)
    grid = Self.shared(try GridGroup(from: container), orInitial: Self.initialGrid)
    motion = Self.shared(try MotionGroup(from: container), orInitial: Self.initialMotion)
    scroll = Self.shared(try ScrollGroup(from: container), orInitial: Self.initialScroll)
    size = Self.shared(try SizeGroup(from: container), orInitial: Self.initialSize)
    snap = Self.shared(try SnapGroup(from: container), orInitial: Self.initialSnap)
    spacing = Self.shared(try SpacingGroup(from: container), orInitial: Self.initialSpacing)
    table = Self.shared(try TableGroup(from: container), orInitial: Self.initialTable)
    text = Self.shared(try TextGroup(from: container), orInitial: Self.initialText)
    timing = Self.shared(try TimingGroup(from: container), orInitial: Self.initialTiming)
  }

  /// Writes an object keyed by CSS property name, leaving out every property
  /// that has its initial value.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: StyleProperty.self)
    try background.value.encode(to: &container)
    try border.value.encode(to: &container)
    try box.value.encode(to: &container)
    try counters.value.encode(to: &container)
    try filter.value.encode(to: &container)
    try flex.value.encode(to: &container)
    try decoration.value.encode(to: &container)
    try font.value.encode(to: &container)
    try grid.value.encode(to: &container)
    try motion.value.encode(to: &container)
    try scroll.value.encode(to: &container)
    try size.value.encode(to: &container)
    try snap.value.encode(to: &container)
    try spacing.value.encode(to: &container)
    try table.value.encode(to: &container)
    try text.value.encode(to: &container)
    try timing.value.encode(to: &container)
  }
}
