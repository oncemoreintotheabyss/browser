/// CSS Color 4, section 14.2, "Binary Search Gamut Mapping with Local
/// MINDE", to sRGB: chroma is reduced in OkLCh at constant lightness and
/// hue until the color clipped to sRGB is less than a just noticeable
/// difference (deltaEOK 0.02) from it. Colors inside sRGB are unchanged.
enum GamutMapping {
  private static let justNoticeableDifference = 0.02
  private static let epsilon = 0.0001

  /// The color's red, green, and blue, each in [0, 1].
  static func sRGB(_ color: ColorValue) -> [Double] {
    let direct = color.converted(to: .sRGB).filledComponents
    if isInGamut(direct) { return direct }
    if direct.contains(where: \.isNaN) { return [0, 0, 0] }
    var current = color.converted(to: .oklch).filledComponents
    if current[0] >= 1 { return [1, 1, 1] }
    if current[0] <= 0 { return [0, 0, 0] }
    var clipped = clip(direct)
    if difference(clipped, current) < justNoticeableDifference { return clipped }
    var minimum = 0.0
    var maximum = current[1]
    var minimumIsInGamut = true
    while maximum - minimum > epsilon {
      let chroma = (minimum + maximum) / 2
      current[1] = chroma
      let candidate = sRGB(fromOklch: current)
      if minimumIsInGamut, isInGamut(candidate) {
        minimum = chroma
        continue
      }
      clipped = clip(candidate)
      let error = difference(clipped, current)
      if error < justNoticeableDifference {
        if justNoticeableDifference - error < epsilon { return clipped }
        minimumIsInGamut = false
        minimum = chroma
      } else {
        maximum = chroma
      }
    }
    return clipped
  }

  private static func sRGB(fromOklch components: [Double]) -> [Double] {
    ColorValue(space: .oklch, components: components, alpha: 1).converted(to: .sRGB)
      .filledComponents
  }

  private static func isInGamut(_ rgb: [Double]) -> Bool {
    rgb.allSatisfy { $0 >= 0 && $0 <= 1 }
  }

  private static func clip(_ rgb: [Double]) -> [Double] {
    rgb.map { min(max($0, 0), 1) }
  }

  /// deltaEOK (section 20.3) between an sRGB color and an OkLCh one: their
  /// distance in Oklab.
  private static func difference(_ rgb: [Double], _ oklch: [Double]) -> Double {
    let first = ColorValue(space: .sRGB, components: rgb, alpha: 1).converted(to: .oklab)
      .filledComponents
    let second = PolarColor.rectangular(oklch, hueIndex: 2)
    return zip(first, second).map { ($0 - $1) * ($0 - $1) }.reduce(0, +).squareRoot()
  }
}
