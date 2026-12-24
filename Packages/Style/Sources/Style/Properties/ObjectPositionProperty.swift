/// `object-position: <position>` (CSS Images 3, section 5.6): where a
/// replaced element's content sits in its box. A `<position>` is a
/// `<bg-position>` without its three-value form (CSS Values 4, section
/// 9.1), so it is kept as one background layer's position and computed
/// as `background-position` is.
enum ObjectPositionProperty {
  static let definition = PropertyDefinition.longhand(.objectPosition, parse)

  static func parse(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    var parts: [PositionPart] = []
    while parts.count < 4, let part = cursor.attempt(PositionPart.parseAllowingLogical) {
      parts.append(part)
    }
    guard parts.count != 3, let axes = PositionPart.axes(of: parts) else { return nil }
    return .backgroundLayers([.position(horizontal: axes.horizontal, vertical: axes.vertical)])
  }
}
