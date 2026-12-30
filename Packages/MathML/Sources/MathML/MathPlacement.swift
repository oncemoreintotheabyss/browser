/// Where a child box goes in the math it is part of, in CSS pixels.
public struct MathPlacement: Sendable, Equatable {
  /// How far the child's margin box starts from the start of the math content.
  public var inlineOffset: Double

  /// How far the child's baseline is above the math's: negative when it is below.
  public var baselineRise: Double

  public init(inlineOffset: Double, baselineRise: Double) {
    self.inlineOffset = inlineOffset
    self.baselineRise = baselineRise
  }
}

extension MathBox {
  /// The box around two or more `children` where they are placed, `inlineSize` wide.
  init(around children: [(box: MathBox, placement: MathPlacement)], inlineSize: Double) {
    let above = { (measure: (MathBox) -> Double) in
      children.map { measure($0.box) + $0.placement.baselineRise }.max() ?? 0
    }
    let below = { (measure: (MathBox) -> Double) in
      children.map { measure($0.box) - $0.placement.baselineRise }.max() ?? 0
    }
    self.init(
      inlineSize: inlineSize, lineAscent: above(\.lineAscent), lineDescent: below(\.lineDescent),
      inkLineAscent: above(\.inkLineAscent), inkLineDescent: below(\.inkLineDescent))
  }
}
