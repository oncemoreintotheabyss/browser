import StyleOutput

/// `math-depth`, `math-shift`, and `math-style`, as CSS text.
enum MathSerialization {
  /// The value of one of them, or nil for any other property.
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String? {
    switch property {
    case .mathDepth: String(style.mathDepth)
    case .mathShift: style.mathShift.rawValue
    case .mathStyle: style.mathStyle.rawValue
    default: nil
    }
  }
}
