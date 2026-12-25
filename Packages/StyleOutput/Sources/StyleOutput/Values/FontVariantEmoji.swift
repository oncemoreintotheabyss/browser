/// The computed value of `font-variant-emoji`: whether emoji are drawn as text or as
/// pictures. Each raw value is the CSS keyword, which is also the JSON form. Typesetting does
/// not apply it yet.
///
/// [CSS Fonts 4, `font-variant-emoji`](https://drafts.csswg.org/css-fonts-4/#font-variant-emoji-prop)
public enum FontVariantEmoji: String, Sendable, Hashable, Codable, CaseIterable {
  case normal
  case text
  case emoji
  case unicode
}
