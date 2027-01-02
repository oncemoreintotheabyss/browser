/// The computed value of `text-justify`: where `text-align: justify` may add
/// room. Each raw value is the CSS keyword, which is also the JSON form.
///
/// [CSS Text 3, section 6.4](https://drafts.csswg.org/css-text-3/#text-justify-property)
///
/// The legacy `distribute` is not a case: it computes to `inter-character`.
public enum TextJustify: String, Sendable, Hashable, Codable, CaseIterable {
  case auto
  case interCharacter = "inter-character"
  case interWord = "inter-word"
  case none
}
