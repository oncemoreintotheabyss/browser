import StyleOutput

/// The lengths and positions of a basic shape or a `ray()`, read from its
/// component values and computed for one element as they are.
///
/// A declaration is checked with ``placeholder`` when it is parsed, and
/// read again with the element's own lengths when it is computed, so the
/// shapes have one typed form, `StyleOutput`'s.
struct ShapeLengths {
  let context: LengthContext

  /// The element, whose writing mode says where `x-start` is.
  let style: ComputedStyle

  /// For checking a value before its element is known: any lengths do.
  static let placeholder = Self(context: .placeholder, style: ComputedStyle())

  /// `<length-percentage>`.
  func lengthPercentage(_ cursor: inout ValueCursor) -> LengthPercentage? {
    cursor.consumeLength(allowsPercentage: true).map(context.lengthPercentage)
  }

  /// `<length-percentage [0,∞]>`.
  func nonNegativeLengthPercentage(_ cursor: inout ValueCursor) -> LengthPercentage? {
    cursor.consumeLength(allowsPercentage: true, range: .nonNegative)
      .map { context.lengthPercentage($0).clampedToNonNegative }
  }

  /// `<length [0,∞]>` in pixels.
  func nonNegativeLength(_ cursor: inout ValueCursor) -> Double? {
    cursor.consumeLength(allowsPercentage: false, range: .nonNegative)
      .map { max(0, context.pixels($0)) }
  }

  /// `<length-percentage>{2}`: a rightward and a downward offset.
  func coordinatePair(_ cursor: inout ValueCursor) -> BackgroundPosition? {
    guard let horizontal = lengthPercentage(&cursor), let vertical = lengthPercentage(&cursor)
    else { return nil }
    return BackgroundPosition(horizontal: horizontal, vertical: vertical)
  }

  /// `<position>`.
  func position(_ cursor: inout ValueCursor) -> BackgroundPosition? {
    guard case .backgroundLayers(let layers) = ObjectPositionProperty.parse(&cursor) else {
      return nil
    }
    return position(of: layers)
  }

  /// The position one of `<position>`'s keywords is by itself, the other
  /// axis `center`.
  func position(ofKeyword keyword: String) -> BackgroundPosition? {
    guard let axes = PositionPart.axes(of: [.keyword(keyword)]) else { return nil }
    return position(of: [.position(horizontal: axes.horizontal, vertical: axes.vertical)])
  }

  /// The position a `<position>` was parsed to, as offsets from the top
  /// left corner.
  func position(of layers: [BackgroundLayerValue]) -> BackgroundPosition? {
    let physical = layers.first.map { LogicalPosition.physical($0, in: style) }
    guard case .position(let horizontal, let vertical) = physical else { return nil }
    return BackgroundPosition(
      horizontal: StyleComputer.offset(horizontal, context),
      vertical: StyleComputer.offset(vertical, context))
  }
}
