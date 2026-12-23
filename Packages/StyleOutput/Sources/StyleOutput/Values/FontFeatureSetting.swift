/// One OpenType feature of a computed `font-feature-settings`: its
/// four-character tag and its value, `on` being 1 and `off` 0.
///
/// [CSS Fonts 4, section 6.12](https://drafts.csswg.org/css-fonts-4/#font-feature-settings-prop)
///
/// In JSON: `{ "tag": "liga", "value": 1 }`.
public struct FontFeatureSetting: Sendable, Hashable, Codable {
  /// The feature's tag, four ASCII characters, case-sensitive.
  public var tag: String

  /// The feature's value: 0 turns it off, 1 on, and higher values pick
  /// an alternate.
  public var value: Int

  public init(tag: String, value: Int) {
    self.tag = tag
    self.value = value
  }
}
