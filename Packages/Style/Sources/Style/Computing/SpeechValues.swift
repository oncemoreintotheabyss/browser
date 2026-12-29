/// An element's computed values of CSS Speech 1's longhands, serialized, by
/// name: what `getComputedStyle()` gives for them. Nothing speaks a page,
/// so no reader needs a typed value; a longhand not set holds its initial
/// value, which `value(of:)` gives.
///
/// [CSS Speech 1](https://drafts.csswg.org/css-speech-1/)
struct SpeechValues: Sendable, Hashable {
  private var values: [String: String] = [:]

  /// Each longhand, with its computed initial value and whether it
  /// inherits. `voice-family`'s initial value is the implementation's own:
  /// here the generic voice `neutral`.
  static let longhands: [String: (initial: String, isInherited: Bool)] = [
    "cue-after": ("none", false),
    "cue-before": ("none", false),
    "pause-after": ("none", false),
    "pause-before": ("none", false),
    "rest-after": ("none", false),
    "rest-before": ("none", false),
    "speak": ("auto", true),
    "speak-as": ("normal", true),
    "voice-balance": ("0", true),
    "voice-duration": ("auto", false),
    "voice-family": ("neutral", true),
    "voice-pitch": ("medium", true),
    "voice-range": ("medium", true),
    "voice-rate": ("normal", true),
    "voice-stress": ("normal", true),
    "voice-volume": ("medium", true),
  ]

  /// The computed value of the longhand `name`; nil for a name that is not one.
  func value(of name: String) -> String? {
    values[name] ?? Self.longhands[name]?.initial
  }

  /// Sets the longhand `name` to `value`, or to its initial value when nil.
  mutating func set(_ name: String, to value: String?) {
    values[name] = value == Self.longhands[name]?.initial ? nil : value
  }

  /// What a child starts from: these values, without those that do not inherit.
  var inherited: Self {
    var child = self
    child.values = values.filter { Self.longhands[$0.key]?.isInherited == true }
    return child
  }
}
