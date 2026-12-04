import Foundation

/// Converting components between color spaces through CIE XYZ relative to
/// D65: CSS Color 4, section 11, with the sample code of section 19.
/// Components are plain numbers here, missing ones already zero.
enum ColorConversion {
  /// The components of `space` as XYZ relative to D65.
  static func toXYZ(_ components: [Double], from space: ColorSpace) -> [Double] {
    typealias Matrices = ColorMatrices
    switch space {
    case .sRGB: return Matrices.multiply(Matrices.linearSRGBToXYZ, linearSRGB(components))
    case .sRGBLinear: return Matrices.multiply(Matrices.linearSRGBToXYZ, components)
    case .displayP3: return Matrices.multiply(Matrices.linearP3ToXYZ, linearSRGB(components))
    case .displayP3Linear: return Matrices.multiply(Matrices.linearP3ToXYZ, components)
    case .a98RGB:
      return Matrices.multiply(
        Matrices.linearA98ToXYZ, components.map { signedPower($0, 563 / 256) })
    case .prophotoRGB:
      let d50 = Matrices.multiply(Matrices.linearProPhotoToXYZ, components.map(linearProPhoto))
      return Matrices.multiply(Matrices.d50ToD65, d50)
    case .rec2020:
      return Matrices.multiply(Matrices.linearRec2020ToXYZ, components.map { signedPower($0, 2.4) })
    case .xyzD65: return components
    case .xyzD50: return Matrices.multiply(Matrices.d50ToD65, components)
    case .lab: return Matrices.multiply(Matrices.d50ToD65, labToXYZD50(components))
    case .lch: return toXYZ(PolarColor.rectangular(components, hueIndex: 2), from: .lab)
    case .oklab: return oklabToXYZ(components)
    case .oklch: return toXYZ(PolarColor.rectangular(components, hueIndex: 2), from: .oklab)
    case .hsl: return toXYZ(PolarColor.hslToSRGB(components), from: .sRGB)
    case .hwb: return toXYZ(PolarColor.hwbToSRGB(components), from: .sRGB)
    }
  }

  /// XYZ relative to D65 as components of `space`. A polar space's hue is
  /// NaN when it is powerless.
  static func fromXYZ(_ xyz: [Double], to space: ColorSpace) -> [Double] {
    typealias Matrices = ColorMatrices
    switch space {
    case .sRGB: return gammaSRGB(Matrices.multiply(Matrices.xyzToLinearSRGB, xyz))
    case .sRGBLinear: return Matrices.multiply(Matrices.xyzToLinearSRGB, xyz)
    case .displayP3: return gammaSRGB(Matrices.multiply(Matrices.xyzToLinearP3, xyz))
    case .displayP3Linear: return Matrices.multiply(Matrices.xyzToLinearP3, xyz)
    case .a98RGB:
      return Matrices.multiply(Matrices.xyzToLinearA98, xyz).map { signedPower($0, 256 / 563) }
    case .prophotoRGB:
      let d50 = Matrices.multiply(Matrices.d65ToD50, xyz)
      return Matrices.multiply(Matrices.xyzToLinearProPhoto, d50).map(gammaProPhoto)
    case .rec2020:
      return Matrices.multiply(Matrices.xyzToLinearRec2020, xyz).map { signedPower($0, 1 / 2.4) }
    case .xyzD65: return xyz
    case .xyzD50: return Matrices.multiply(Matrices.d65ToD50, xyz)
    case .lab: return xyzD50ToLab(Matrices.multiply(Matrices.d65ToD50, xyz))
    case .lch: return PolarColor.polar(fromXYZ(xyz, to: .lab), epsilon: 0.0015)
    case .oklab: return xyzToOklab(xyz)
    case .oklch: return PolarColor.polar(xyzToOklab(xyz), epsilon: 0.000_004)
    case .hsl: return PolarColor.sRGBToHSL(fromXYZ(xyz, to: .sRGB))
    case .hwb: return PolarColor.sRGBToHWB(fromXYZ(xyz, to: .sRGB))
    }
  }

  /// `lin_sRGB`: the sRGB transfer function undone, extended to negative
  /// values by reflection.
  static func linearSRGB(_ components: [Double]) -> [Double] {
    components.map { value in
      let magnitude = Swift.abs(value)
      if magnitude <= 0.040_45 { return value / 12.92 }
      return copysign(pow((magnitude + 0.055) / 1.055, 2.4), value)
    }
  }

  /// `gam_sRGB`.
  static func gammaSRGB(_ components: [Double]) -> [Double] {
    components.map { value in
      let magnitude = Swift.abs(value)
      if magnitude > 0.003_130_8 { return copysign(1.055 * pow(magnitude, 1 / 2.4) - 0.055, value) }
      return 12.92 * value
    }
  }

  private static func signedPower(_ value: Double, _ exponent: Double) -> Double {
    copysign(pow(Swift.abs(value), exponent), value)
  }

  private static func linearProPhoto(_ value: Double) -> Double {
    Swift.abs(value) <= 16.0 / 512 ? value / 16 : signedPower(value, 1.8)
  }

  private static func gammaProPhoto(_ value: Double) -> Double {
    Swift.abs(value) >= 1.0 / 512 ? signedPower(value, 1 / 1.8) : 16 * value
  }

  private static let labEpsilon = 216.0 / 24389
  private static let labKappa = 24389.0 / 27

  /// `Lab_to_XYZ`, to D50.
  private static func labToXYZD50(_ lab: [Double]) -> [Double] {
    let lightness116 = lab[0] / 116
    let a500 = lab[1] / 500
    let b200 = lab[2] / 200
    let middle = lightness116 + 16.0 / 116
    let first = middle + a500
    let last = middle - b200
    let xyz = [
      pow(first, 3) > labEpsilon ? pow(first, 3) : (lightness116 + a500) * (116 / labKappa),
      lab[0] > labKappa * labEpsilon ? pow((lab[0] + 16) / 116, 3) : lab[0] / labKappa,
      pow(last, 3) > labEpsilon ? pow(last, 3) : (lightness116 - b200) * (116 / labKappa),
    ]
    return zip(xyz, ColorMatrices.d50White).map { $0 * $1 }
  }

  /// `XYZ_to_Lab`, from D50.
  private static func xyzD50ToLab(_ xyz: [Double]) -> [Double] {
    let scaled = zip(xyz, ColorMatrices.d50White).map { $0 / $1 }
    let function = scaled.map { $0 > labEpsilon ? cbrt($0) : (labKappa * $0 + 16) / 116 }
    return [
      116 * function[1] - 16, 500 * (function[0] - function[1]), 200 * (function[1] - function[2]),
    ]
  }

  private static func xyzToOklab(_ xyz: [Double]) -> [Double] {
    let lms = ColorMatrices.multiply(ColorMatrices.xyzToLMS, xyz)
    return ColorMatrices.multiply(ColorMatrices.lmsToOklab, lms.map { cbrt($0) })
  }

  private static func oklabToXYZ(_ oklab: [Double]) -> [Double] {
    let lms = ColorMatrices.multiply(ColorMatrices.oklabToLMS, oklab)
    return ColorMatrices.multiply(ColorMatrices.lmsToXYZ, lms.map { $0 * $0 * $0 })
  }
}
