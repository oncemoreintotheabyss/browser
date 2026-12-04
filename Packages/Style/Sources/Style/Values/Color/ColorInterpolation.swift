import CSSParser

/// Interpolating two colors: CSS Color 4, section 13. Both are converted
/// to the interpolation space with missing components carried forward
/// (13.4), missing components take the other color's value, hues are
/// fixed up (13.6), and the components are interpolated premultiplied by
/// alpha (13.5).
enum ColorInterpolation {
  /// `<hue-interpolation-method>`.
  enum HueMethod: String {
    case decreasing, increasing, longer, shorter
  }

  /// `<color-interpolation-method>`: a space, and for a polar space how
  /// hues are interpolated.
  struct Method {
    var space: ColorSpace
    var hue: HueMethod

    init(space: ColorSpace, hue: HueMethod) {
      self.space = space
      self.hue = hue
    }

    /// The tokens after `in`: a space, then `<hue-interpolation-method>`
    /// for a polar space only.
    init?(parsing values: ArraySlice<CSSComponentValue>) {
      let names = values.compactMap { value -> String? in
        if case .identifier(let name) = value.tokenKind { name.lowercased() } else { nil }
      }
      guard names.count == values.count, let first = names.first,
        let space = ColorSpace.named(first, isInterpolation: true)
      else { return nil }
      self.space = space
      hue = .shorter
      switch names.count {
      case 1: break
      case 3:
        guard space.hueIndex != nil, names[2] == "hue", let method = HueMethod(rawValue: names[1])
        else { return nil }
        hue = method
      default: return nil
      }
    }
  }

  /// `color` in `space`, with missing components carried forward to their
  /// analogous components, and a whole missing analogous set to the other
  /// space's.
  static func converted(_ color: ColorValue, to space: ColorSpace) -> ColorValue {
    guard color.space != space else { return color }
    var result = color.converted(to: space)
    let source = color.space.analogousComponents
    let destination = space.analogousComponents
    for (index, kind) in destination.enumerated() {
      guard let kind, let sourceIndex = source.firstIndex(of: kind) else { continue }
      if color.components[sourceIndex] == nil { result.components[index] = nil }
    }
    let unmatchedSource = source.indices.filter { index in
      source[index].map { !destination.contains($0) } ?? true
    }
    if !unmatchedSource.isEmpty, unmatchedSource.allSatisfy({ color.components[$0] == nil }) {
      for index in destination.indices
      where destination[index].map({ !source.contains($0) }) ?? true {
        result.components[index] = nil
      }
    }
    result.alpha = color.alpha
    return result
  }

  static func interpolate(
    _ first: ColorValue, _ second: ColorValue, progress: Double, method: Method
  ) -> ColorValue {
    var start = converted(first, to: method.space)
    var end = converted(second, to: method.space)
    for index in 0..<3 {
      if start.components[index] == nil { start.components[index] = end.components[index] }
      if end.components[index] == nil { end.components[index] = start.components[index] }
    }
    if start.alpha == nil { start.alpha = end.alpha }
    if end.alpha == nil { end.alpha = start.alpha }
    let hueIndex = method.space.hueIndex
    if let hueIndex, let startHue = start.components[hueIndex],
      let endHue = end.components[hueIndex]
    {
      let fixed = fixHues(startHue, endHue, method.hue)
      start.components[hueIndex] = fixed.start
      end.components[hueIndex] = fixed.end
    }
    let startAlpha = start.alpha ?? 1
    let endAlpha = end.alpha ?? 1
    let alpha = startAlpha + (endAlpha - startAlpha) * progress
    var components: [Double?] = []
    for index in 0..<3 {
      guard let origin = start.components[index], let target = end.components[index] else {
        components.append(nil)
        continue
      }
      if index == hueIndex {
        components.append(origin + (target - origin) * progress)
        continue
      }
      let premultiplied =
        origin * startAlpha + (target * endAlpha - origin * startAlpha) * progress
      components.append(alpha == 0 ? premultiplied : premultiplied / alpha)
    }
    let hue = hueIndex.flatMap { components[$0] }
    if let hueIndex, let hue { components[hueIndex] = PolarColor.normalizedHue(hue) }
    return ColorValue(
      space: method.space, components: components, alpha: start.alpha == nil ? nil : alpha)
  }

  /// Section 13.6: the hues in [0, 360), then adjusted for the method.
  private static func fixHues(_ first: Double, _ second: Double, _ method: HueMethod)
    -> (start: Double, end: Double)
  {
    var start = PolarColor.normalizedHue(first)
    var end = PolarColor.normalizedHue(second)
    let difference = end - start
    switch method {
    case .shorter:
      if difference > 180 { start += 360 } else if difference < -180 { end += 360 }
    case .longer:
      if difference > 0, difference < 180 {
        start += 360
      } else if difference > -180, difference <= 0 {
        end += 360
      }
    case .increasing:
      if end < start { end += 360 }
    case .decreasing:
      if start < end { start += 360 }
    }
    return (start, end)
  }
}
