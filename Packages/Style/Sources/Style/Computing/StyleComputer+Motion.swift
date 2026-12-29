import StyleOutput

extension StyleComputer {
  /// `offset-anchor`, `offset-distance`, `offset-position`, and
  /// `offset-rotate` (Motion Path 1): positions as `object-position`
  /// computes them, the distance a computed `<length-percentage>`, and the
  /// rotation an angle, `reverse` being `auto` and 180 degrees more.
  func computeMotion(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    let context = lengths(of: style)
    switch (property, value) {
    case (.offsetAnchor, .keyword("auto")):
      style.update(\.offsetAnchor, to: .auto)
    case (.offsetAnchor, .backgroundLayers(let layers)):
      guard let position = position(of: layers, in: style, context) else { return }
      style.update(\.offsetAnchor, to: .position(position))
    case (.offsetDistance, .length(let length)):
      style.update(\.offsetDistance, to: context.lengthPercentage(length))
    case (.offsetPosition, .keyword("auto")):
      style.update(\.offsetPosition, to: .auto)
    case (.offsetPosition, .keyword("normal")):
      style.update(\.offsetPosition, to: .normal)
    case (.offsetPosition, .backgroundLayers(let layers)):
      guard let position = position(of: layers, in: style, context) else { return }
      style.update(\.offsetPosition, to: .position(position))
    case (.offsetRotate, .list(let parts)):
      style.update(\.offsetRotate, to: Self.rotation(parts))
    default:
      break
    }
  }

  private func position(
    of layers: [BackgroundLayerValue], in style: ComputedStyle, _ context: LengthContext
  ) -> BackgroundPosition? {
    let physical = layers.first.map { LogicalPosition.physical($0, in: style) }
    guard case .position(let horizontal, let vertical) = physical else { return nil }
    return BackgroundPosition(
      horizontal: Self.offset(horizontal, context), vertical: Self.offset(vertical, context))
  }

  /// `[ auto | reverse ] || <angle>`: its keyword, then its angle in degrees.
  private static func rotation(_ parts: [SpecifiedValue]) -> OffsetRotate {
    var rotation = OffsetRotate(isAuto: false, degrees: 0)
    for part in parts {
      switch part {
      case .keyword("auto"): rotation.isAuto = true
      case .keyword("reverse"):
        rotation.isAuto = true
        rotation.degrees += 180
      case .number(let degrees): rotation.degrees += degrees
      default: break
      }
    }
    return rotation
  }
}
