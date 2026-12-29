/// An element's computed values of Scroll-driven Animations 1's longhands,
/// serialized, by name: what `getComputedStyle()` gives for them. The
/// animations that read them would run in Style, and none do yet, so no
/// reader needs a typed value; a longhand not set holds its initial value,
/// which `value(of:)` gives. None inherit.
///
/// [Scroll-driven Animations 1](https://drafts.csswg.org/scroll-animations-1/)
struct TimelineValues: Sendable, Hashable {
  private var values: [String: String] = [:]

  /// Each longhand, with its computed initial value.
  static let longhands: [String: String] = [
    "animation-range-end": "normal",
    "animation-range-start": "normal",
    "scroll-timeline-axis": "block",
    "scroll-timeline-name": "none",
    "timeline-scope": "none",
    "view-timeline-axis": "block",
    "view-timeline-inset": "auto",
    "view-timeline-name": "none",
  ]

  /// The computed value of the longhand `name`; nil for a name that is not one.
  func value(of name: String) -> String? {
    values[name] ?? Self.longhands[name]
  }

  /// Sets the longhand `name` to `value`, or to its initial value when nil.
  mutating func set(_ name: String, to value: String?) {
    values[name] = value == Self.longhands[name] ? nil : value
  }
}
