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

  /// The computed `counter-reset`, `counter-increment`, and `counter-set`
  /// (CSS Lists 3, section 4): what the element does to counters. Not
  /// inherited.
  var counters = CounterProperties.Computed()

  /// The computed `color-scheme` (CSS Color Adjust 1, section 2.1).
  /// Inherited.
  var colorScheme = ColorSchemeValue.normal

  /// The color scheme `light-dark()`, the system colors, and the initial
  /// `color` were resolved in.
  var usedColorScheme = ColorScheme.light

  /// What the root element's parent would be: nothing set, nothing
  /// inherited.
  static let initial = Self(style: .initial, customProperties: [:], content: .normal)

  /// Hashes how many custom properties there are, not what they hold: a page
  /// can set hundreds on its root, every element inherits them, and hashing
  /// them all for each style cache key was most of the time styling such a
  /// page took (#765). Equality still compares them, and inherited ones are
  /// one shared dictionary, so that comparison is quick.
  func hash(into hasher: inout Hasher) {
    hasher.combine(style)
    hasher.combine(customProperties.count)
    hasher.combine(content)
    hasher.combine(counters)
    hasher.combine(colorScheme)
    hasher.combine(usedColorScheme)
  }
}
