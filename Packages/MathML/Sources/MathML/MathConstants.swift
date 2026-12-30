import CoreText

/// A font's constants for laying out math, in CSS pixels at its size: from its `MATH` table, or
/// MathML Core's fallbacks for a font without one.
///
/// [MathML Core, section 5.1](https://w3c.github.io/mathml-core/#layout-constants-mathconstants)
public struct MathConstants: Sendable, Equatable {
  private let values: [MathConstant: Double]

  public init(font: CTFont) {
    let fallbacks = MathConstantFallbacks(font: font)
    let table = FontTable("MATH", of: font)
    // The header is the version, in two numbers, and then the offset of MathConstants.
    let start = table?.unsigned(at: 4)
    let pixelsPerUnit = CTFontGetSize(font) / Double(CTFontGetUnitsPerEm(font))
    var values: [MathConstant: Double] = [:]
    for constant in MathConstant.allCases {
      // Four numbers of two bytes, and then records of a value and a device table's offset.
      let units = start.flatMap { table?.signed(at: $0 + 8 + constant.rawValue * 4) }
      values[constant] = (units.map(Double.init) ?? fallbacks[constant]) * pixelsPerUnit
    }
    self.values = values
  }

  subscript(_ constant: MathConstant) -> Double { values[constant] ?? 0 }

  /// The thickness of a fraction's bar when `linethickness` does not say.
  public var fractionRuleThickness: Double { self[.fractionRuleThickness] }
}
