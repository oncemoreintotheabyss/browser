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

  /// The computed `color-scheme` (CSS Color Adjust 1, section 2.1).
  /// Inherited.
  var colorScheme = ColorSchemeValue.normal

  /// The computed `page` (CSS Paged Media 3), kept for `getComputedStyle()`
  /// until something paginates. Not inherited.
  var page = PageName.auto

  /// The computed speech properties (CSS Speech 1), kept for
  /// `getComputedStyle()` until something speaks.
  var speech = SpeechValues()

  /// The computed scroll-driven animation properties (Scroll-driven
  /// Animations 1), kept for `getComputedStyle()` until something animates
  /// by them. None inherit.
  var timelines = TimelineValues()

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
    hasher.combine(colorScheme)
    hasher.combine(page)
    hasher.combine(speech)
    hasher.combine(timelines)
    hasher.combine(usedColorScheme)
  }
}
