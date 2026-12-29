import Foundation
import StyleOutput

extension StyleComputer {
  /// `math-depth`, `math-shift`, and `math-style`: MathML Core, section 4.
  func computeMath(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch (property, value) {
    case (.mathDepth, _):
      style.update(\.mathDepth, to: mathDepth(value))
    case (.mathShift, .keyword(let keyword)):
      if let shift = MathShift(rawValue: keyword) { style.update(\.mathShift, to: shift) }
    case (.mathStyle, .keyword(let keyword)):
      if let mathStyle = MathStyle(rawValue: keyword) { style.update(\.mathStyle, to: mathStyle) }
    default:
      break
    }
  }

  /// "If the specified value of math-depth is auto-add and the inherited
  /// value of math-style is compact then the computed value of math-depth
  /// of the element is its inherited value plus one. If the specified value
  /// of math-depth is of the form add(<integer>) then the computed value of
  /// math-depth of the element is its inherited value plus the specified
  /// integer. If the specified value of math-depth is of the form <integer>
  /// then the computed value of math-depth of the element is the specified
  /// integer. Otherwise, the computed value of math-depth of the element is
  /// the inherited one."
  private func mathDepth(_ value: SpecifiedValue) -> Int {
    let inherited = parent.style.mathDepth
    switch value {
    case .keyword("auto-add"):
      return parent.style.mathStyle == .compact ? inherited.addingClamped(1) : inherited
    case .mathDepthAddition(let addition):
      return inherited.addingClamped(addition)
    case .integer(let integer):
      return integer
    default:
      return inherited
    }
  }

  /// MathML Core's scale factor from the parent's `math-depth` to the
  /// element's, by which `font-size: math` multiplies the parent's font
  /// size. Fonts are not read for an OpenType MATH table, so every step of
  /// depth scales by 0.71 (see Decisions).
  func mathScaleFactor(to depth: Int) -> Double {
    let steps = Double(depth) - Double(parent.style.mathDepth)
    return pow(Self.mathScaleDown, steps)
  }

  /// MathML Core's C, the scale of one step of depth without a MATH table.
  static let mathScaleDown = 0.71
}

extension Int {
  /// The sum, held to `Int`'s range rather than trapping on overflow.
  fileprivate func addingClamped(_ other: Int) -> Int {
    let (sum, overflow) = addingReportingOverflow(other)
    guard overflow else { return sum }
    return other > 0 ? .max : .min
  }
}
