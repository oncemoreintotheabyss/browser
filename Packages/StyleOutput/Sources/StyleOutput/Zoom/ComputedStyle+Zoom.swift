extension ComputedStyle {
  /// Multiplies every length by `factor`. Percentages, keywords, and
  /// numbers that are not lengths stay as they are.
  ///
  /// One line per property that can hold a length, in alphabetical order
  /// within its half; `every-property-zoomed.json` pins them.
  mutating func scaleLengths(by factor: Double) {
    scaleBoxLengths(by: factor)
    scaleDecorationLengths(by: factor)
  }

  /// The properties that size, space, and place boxes and text.
  private mutating func scaleBoxLengths(by factor: Double) {
    scale(\.baselineShift, by: factor)
    scale(\.borderBottomWidth, by: factor)
    scale(\.borderLeftWidth, by: factor)
    scale(\.borderRightWidth, by: factor)
    scale(\.borderSpacing, by: factor)
    scale(\.borderTopWidth, by: factor)
    scale(\.bottom, by: factor)
    scale(\.columnGap, by: factor)
    scale(\.flexBasis, by: factor)
    scale(\.fontSize, by: factor)
    scale(\.gridAutoColumns, by: factor)
    scale(\.gridAutoRows, by: factor)
    scale(\.gridTemplateColumns, by: factor)
    scale(\.gridTemplateRows, by: factor)
    scale(\.height, by: factor)
    scale(\.left, by: factor)
    scale(\.letterSpacing, by: factor)
    scale(\.lineHeight, by: factor)
    scale(\.marginBottom, by: factor)
    scale(\.marginLeft, by: factor)
    scale(\.marginRight, by: factor)
    scale(\.marginTop, by: factor)
    scale(\.maxHeight, by: factor)
    scale(\.maxWidth, by: factor)
    scale(\.minHeight, by: factor)
    scale(\.minWidth, by: factor)
    scale(\.paddingBottom, by: factor)
    scale(\.paddingLeft, by: factor)
    scale(\.paddingRight, by: factor)
    scale(\.paddingTop, by: factor)
    scale(\.right, by: factor)
    scale(\.rowGap, by: factor)
    scale(\.tabSize, by: factor)
    scale(\.textIndent, by: factor)
    scale(\.top, by: factor)
    scale(\.width, by: factor)
    scale(\.wordSpacing, by: factor)
  }

  /// The properties that draw, move, and scroll boxes laid out already.
  private mutating func scaleDecorationLengths(by factor: Double) {
    scale(\.backgroundImage, by: factor)
    scale(\.backgroundPositionX, by: factor)
    scale(\.backgroundPositionY, by: factor)
    scale(\.backgroundSize, by: factor)
    scale(\.borderBottomLeftRadius, by: factor)
    scale(\.borderBottomRightRadius, by: factor)
    scale(\.borderTopLeftRadius, by: factor)
    scale(\.borderTopRightRadius, by: factor)
    scale(\.boxShadow, by: factor)
    scale(\.objectPosition, by: factor)
    scale(\.offsetAnchor, by: factor)
    scale(\.offsetDistance, by: factor)
    scale(\.offsetPath, by: factor)
    scale(\.offsetPosition, by: factor)
    scale(\.overflowClipMarginBottom, by: factor)
    scale(\.overflowClipMarginLeft, by: factor)
    scale(\.overflowClipMarginRight, by: factor)
    scale(\.overflowClipMarginTop, by: factor)
    scale(\.scrollMarginBottom, by: factor)
    scale(\.scrollMarginLeft, by: factor)
    scale(\.scrollMarginRight, by: factor)
    scale(\.scrollMarginTop, by: factor)
    scale(\.scrollPaddingBottom, by: factor)
    scale(\.scrollPaddingLeft, by: factor)
    scale(\.scrollPaddingRight, by: factor)
    scale(\.scrollPaddingTop, by: factor)
    scale(\.textDecorationThickness, by: factor)
    scale(\.textShadow, by: factor)
    scale(\.textUnderlineOffset, by: factor)
    scale(\.transform, by: factor)
    scale(\.transformOrigin, by: factor)
  }

  /// Scales one property, writing it only when that changes it, so that a
  /// group of properties with no lengths set stays shared.
  private mutating func scale<Value: LengthScalable & Equatable>(
    _ property: WritableKeyPath<Self, Value>, by factor: Double
  ) {
    let scaled = self[keyPath: property].scaled(by: factor)
    if scaled != self[keyPath: property] { self[keyPath: property] = scaled }
  }
}
