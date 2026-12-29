import StyleOutput

/// The properties that say how a scroll container scrolls, as CSS text.
enum ScrollSerialization {
  /// The value of one of them, or the empty string for any other property.
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String {
    switch property {
    case .overflowAnchor: style.overflowAnchor.rawValue
    default: ""
    }
  }
}
