/// `transform-origin` (CSS Transforms 1, section 4): one or two values of a
/// position, and after two of them a `<length>` for the z axis. Kept as the
/// position, as `object-position`'s is, and the length.
enum TransformOriginProperty {
  static let definition = PropertyDefinition.longhand(.transformOrigin, parse)

  static func parse(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    guard let first = cursor.attempt(PositionPart.parse) else { return nil }
    let second = cursor.attempt(PositionPart.parse)
    guard let axes = PositionPart.axes(of: [first, second].compactMap(\.self)) else { return nil }
    let depth = second == nil ? nil : cursor.consumeLength(allowsPercentage: false)
    let position = BackgroundLayerValue.position(
      horizontal: axes.horizontal, vertical: axes.vertical)
    return .list([.backgroundLayers([position]), .length(depth ?? .zero)])
  }
}
