/// Converts CoreText's normalized font traits, which run from -1 to 1 with
/// 0 for a regular face, to the scales CSS uses.
enum CoreTextTraitScale {
  /// The CoreText weight of each named CSS weight. These are the values
  /// CoreText reports for system faces from ultralight (100) to black
  /// (900), and the values AppKit and UIKit publish as their weight
  /// constants.
  private static let weightStops: [(trait: Double, weight: Double)] = [
    (-1.0, 1),
    (-0.8, 100),
    (-0.6, 200),
    (-0.4, 300),
    (0.0, 400),
    (0.23, 500),
    (0.3, 600),
    (0.4, 700),
    (0.56, 800),
    (0.62, 900),
    (1.0, 1000),
  ]

  /// The CSS weight, 1 to 1000, for a `kCTFontWeightTrait` value. Values
  /// between two named weights are placed in proportion between them.
  static func weight(fromTrait trait: Double) -> Double {
    guard let last = weightStops.last, let first = weightStops.first else { return 400 }
    guard trait > first.trait else { return first.weight }

    for (lower, upper) in zip(weightStops, weightStops.dropFirst()) where trait <= upper.trait {
      let fraction = (trait - lower.trait) / (upper.trait - lower.trait)
      let weight = lower.weight + fraction * (upper.weight - lower.weight)
      return weight.rounded()
    }
    return last.weight
  }

  /// The CSS stretch percentage for a `kCTFontWidthTrait` value: condensed
  /// faces report -0.2 (75%) and expanded ones 0.2 (125%). Clamped to the
  /// range CSS names, 50% to 200%.
  static func stretch(fromTrait trait: Double) -> Double {
    let percentage = (100 + trait * 125).rounded()
    return min(max(percentage, 50), 200)
  }
}
