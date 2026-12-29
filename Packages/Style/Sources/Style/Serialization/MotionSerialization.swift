import StyleOutput

/// The Motion Path properties `StyleOutput` carries, as CSS text.
enum MotionSerialization {
  /// The value of one of them, or nil for any other property.
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String? {
    switch property {
    case .offsetAnchor: anchor(style.offsetAnchor)
    case .offsetDistance: ComputedValueSerialization.lengthPercentage(style.offsetDistance)
    case .offsetPosition: position(style.offsetPosition)
    case .offsetRotate: rotation(style.offsetRotate)
    default: nil
    }
  }

  private static func anchor(_ value: OffsetAnchor) -> String {
    switch value {
    case .auto: "auto"
    case .position(let position): self.position(position)
    }
  }

  private static func position(_ value: OffsetPosition) -> String {
    switch value {
    case .auto: "auto"
    case .normal: "normal"
    case .position(let position): self.position(position)
    }
  }

  private static func position(_ position: BackgroundPosition) -> String {
    ComputedValueSerialization.lengthPercentage(position.horizontal) + " "
      + ComputedValueSerialization.lengthPercentage(position.vertical)
  }

  /// `auto` and its angle when not 0, or the angle alone.
  private static func rotation(_ value: OffsetRotate) -> String {
    let angle = ComputedValueSerialization.number(value.degrees) + "deg"
    guard value.isAuto else { return angle }
    return value.degrees == 0 ? "auto" : "auto " + angle
  }
}
