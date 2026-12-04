import CSSParser
import StyleOutput

/// Everything the cascade computes for an element or pseudo-element: the
/// `StyleOutput` style, and what Style keeps for itself.
struct ComputedElement: Hashable {
  var style: ComputedStyle

  /// Custom properties with `var()` resolved, by name. They inherit, so a
  /// child starts from its parent's.
  var customProperties: [String: [CSSComponentValue]]

  /// The computed `content`, read for `::before` and `::after`.
  var content: GeneratedContent

  /// What the root element's parent would be: nothing set, nothing
  /// inherited.
  static let initial = Self(style: .initial, customProperties: [:], content: .normal)
}
