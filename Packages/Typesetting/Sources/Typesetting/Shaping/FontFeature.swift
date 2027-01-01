/// One OpenType feature setting, as CSS `font-feature-settings` gives it:
/// `"liga" 0`, `"smcp"` (value 1), `"swsh" 2`.
public struct FontFeature: Sendable, Hashable {
  /// The feature's four-letter OpenType tag, such as `liga` or `smcp`.
  public var tag: String

  /// The value: 0 turns the feature off, 1 turns it on, and larger values
  /// pick an alternate.
  public var value: Int

  /// Creates a feature setting.
  public init(tag: String, value: Int = 1) {
    self.tag = tag
    self.value = value
  }

  /// The optional ligatures off, which CSS Text 3 §7.2 asks for when
  /// letter spacing is not zero: common, contextual, discretionary, and
  /// historical ligatures.
  public static let optionalLigaturesOff = ["liga", "clig", "dlig", "hlig"].map {
    FontFeature(tag: $0, value: 0)
  }
}
