import StyleOutput

extension KeywordSerialization {
  /// `aspect-ratio`: `auto` first, and a ratio's two numbers, always both.
  static func aspectRatio(_ ratio: AspectRatio) -> String {
    switch ratio {
    case .auto: "auto"
    case .autoOr(let width, let height): "auto " + self.ratio(width, height)
    case .ratio(let width, let height): self.ratio(width, height)
    }
  }

  private static func ratio(_ width: Double, _ height: Double) -> String {
    ComputedValueSerialization.number(width) + " / " + ComputedValueSerialization.number(height)
  }
}
