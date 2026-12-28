import StyleOutput

extension ValueDescription {
  /// `font-feature-settings`: each feature's tag and value, `normal` when
  /// there are none.
  static func fontFeatureSettings(_ settings: [FontFeatureSetting]) -> String {
    guard !settings.isEmpty else { return "features normal" }
    return "features " + settings.map { "\($0.tag)=\($0.value)" }.joined(separator: " ")
  }
}
