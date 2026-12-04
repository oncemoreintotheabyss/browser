import Foundation

/// The cylindrical polar color spaces and their rectangular forms: CSS
/// Color 4, section 7.1 (`hslToRgb`), 7.2 (`rgbToHsl`), 8.1 and 8.2 (HWB),
/// and 9.4 and 9.5 (LCH and Lab). A hue that comes out powerless is NaN.
enum PolarColor {
  /// Lightness, chroma, and hue as lightness, a, and b.
  static func rectangular(_ components: [Double], hueIndex: Int) -> [Double] {
    let hue = components[hueIndex] * .pi / 180
    return [components[0], components[1] * cos(hue), components[1] * sin(hue)]
  }

  /// Lightness, a, and b as lightness, chroma, and hue in [0, 360); the
  /// hue is NaN when the chroma is at most `epsilon`.
  static func polar(_ components: [Double], epsilon: Double) -> [Double] {
    let chroma = (components[1] * components[1] + components[2] * components[2]).squareRoot()
    var hue = atan2(components[2], components[1]) * 180 / .pi
    if hue < 0 { hue += 360 }
    if chroma <= epsilon { hue = .nan }
    return [components[0], chroma, hue]
  }

  /// `hslToRgb`, with saturation and lightness from 0 to 100.
  static func hslToSRGB(_ components: [Double]) -> [Double] {
    let hue = normalizedHue(components[0])
    let saturation = components[1] / 100
    let lightness = components[2] / 100
    func channel(_ offset: Double) -> Double {
      let position = (offset + hue / 30).truncatingRemainder(dividingBy: 12)
      let amount = saturation * min(lightness, 1 - lightness)
      return lightness - amount * max(-1, min(position - 3, 9 - position, 1))
    }
    return [channel(0), channel(8), channel(4)]
  }

  /// `hwbToRgb`, with whiteness and blackness from 0 to 100.
  static func hwbToSRGB(_ components: [Double]) -> [Double] {
    let white = components[1] / 100
    let black = components[2] / 100
    if white + black >= 1 {
      let gray = white / (white + black)
      return [gray, gray, gray]
    }
    let rgb = hslToSRGB([components[0], 100, 50])
    return rgb.map { $0 * (1 - white - black) + white }
  }

  /// `rgbToHsl` (the "better" version of section 7.2).
  static func sRGBToHSL(_ rgb: [Double]) -> [Double] {
    let maximum = rgb.max() ?? 0
    let minimum = rgb.min() ?? 0
    let lightness = (minimum + maximum) / 2
    let difference = maximum - minimum
    let epsilon = 1.0 / 100_000
    var hue = Double.nan
    var saturation = 0.0
    if difference != 0 {
      let isExtreme = Swift.abs(lightness) <= epsilon || Swift.abs(1 - lightness) < epsilon
      saturation = isExtreme ? 0 : (maximum - lightness) / min(lightness, 1 - lightness)
      hue = rgbHue(rgb, maximum: maximum, difference: difference)
    }
    if saturation < 0 {
      hue += 180
      saturation = Swift.abs(saturation)
    }
    if hue >= 360 { hue -= 360 }
    if saturation <= epsilon {
      hue = .nan
      saturation = 0
    }
    return [hue, saturation * 100, lightness * 100]
  }

  /// `rgbToHwb`.
  static func sRGBToHWB(_ rgb: [Double]) -> [Double] {
    let maximum = rgb.max() ?? 0
    let minimum = rgb.min() ?? 0
    let difference = maximum - minimum
    var hue = difference == 0 ? .nan : rgbHue(rgb, maximum: maximum, difference: difference)
    if hue >= 360 { hue -= 360 }
    let white = minimum
    let black = 1 - maximum
    if white + black >= 1 - 1.0 / 100_000 { hue = .nan }
    return [hue, white * 100, black * 100]
  }

  private static func rgbHue(_ rgb: [Double], maximum: Double, difference: Double) -> Double {
    let red = rgb[0]
    let green = rgb[1]
    let blue = rgb[2]
    let sector: Double
    switch maximum {
    case red: sector = (green - blue) / difference + (green < blue ? 6 : 0)
    case green: sector = (blue - red) / difference + 2
    default: sector = (red - green) / difference + 4
    }
    return sector * 60
  }

  /// A hue in degrees, in [0, 360).
  static func normalizedHue(_ degrees: Double) -> Double {
    guard degrees.isFinite else { return 0 }
    let remainder = degrees.truncatingRemainder(dividingBy: 360)
    return remainder < 0 ? remainder + 360 : remainder
  }
}
