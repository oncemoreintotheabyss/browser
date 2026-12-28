import Style

extension ValueDescription {
  /// `box-shadow` or `text-shadow`: each shadow's parts in order, `none`
  /// when there are none.
  static func shadows(_ shadows: [SpecifiedShadow]) -> String {
    guard !shadows.isEmpty else { return "none" }
    return shadows.map { shadow in
      ([shadow.isInset ? "inset" : nil, shadow.color.map(color)]
        + [shadow.offsetX, shadow.offsetY].map(length)
        + [shadow.blur.map(length), shadow.spread.map(length)])
        .compactMap(\.self).joined(separator: " ")
    }.joined(separator: ", ")
  }
}
