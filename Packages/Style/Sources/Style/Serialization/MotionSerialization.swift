import CSSParser
import StyleOutput

/// The Motion Path properties `StyleOutput` carries, as CSS text.
enum MotionSerialization {
  /// The value of one of them, or nil for any other property.
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String? {
    switch property {
    case .offsetAnchor: anchor(style.offsetAnchor)
    case .offsetDistance: ComputedValueSerialization.lengthPercentage(style.offsetDistance)
    case .offsetPath: path(style.offsetPath)
    case .offsetPosition: position(style.offsetPosition)
    case .offsetRotate: rotation(style.offsetRotate)
    default: nil
    }
  }

  private static func anchor(_ value: OffsetAnchor) -> String {
    switch value {
    case .auto: "auto"
    case .position(let position): BasicShapeSerialization.position(position)
    }
  }

  /// The path, then its box when that is not the `border-box` it defaults to.
  private static func path(_ value: OffsetPath) -> String {
    guard case .path(let source, let box) = value else { return "none" }
    let path =
      switch source {
      case .ray(let ray): self.ray(ray)
      case .shape(let shape): BasicShapeSerialization.text(of: shape)
      case .url(let url): "url(" + CSSSerialization.string(url) + ")"
      case nil: box.rawValue
      }
    return source == nil || box == .borderBox ? path : path + " " + box.rawValue
  }

  /// `ray()`'s arguments in the order of its grammar.
  private static func ray(_ ray: OffsetRay) -> String {
    var parts = [ComputedValueSerialization.number(ray.degrees) + "deg"]
    if ray.size != .closestSide { parts.append(ray.size.rawValue) }
    if ray.contains { parts.append("contain") }
    if let position = ray.position {
      parts.append("at " + BasicShapeSerialization.position(position))
    }
    return "ray(\(parts.joined(separator: " ")))"
  }

  private static func position(_ value: OffsetPosition) -> String {
    switch value {
    case .auto: "auto"
    case .normal: "normal"
    case .position(let position): BasicShapeSerialization.position(position)
    }
  }

  /// `auto` and its angle when not 0, or the angle alone.
  private static func rotation(_ value: OffsetRotate) -> String {
    let angle = ComputedValueSerialization.number(value.degrees) + "deg"
    guard value.isAuto else { return angle }
    return value.degrees == 0 ? "auto" : "auto " + angle
  }
}
