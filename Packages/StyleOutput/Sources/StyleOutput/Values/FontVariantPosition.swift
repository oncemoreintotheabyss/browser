/// The computed value of `font-variant-position`: whether to use subscript or superscript
/// glyphs. Each raw value is the CSS keyword, which is also the JSON form. Typesetting does
/// not apply it yet.
///
/// [CSS Fonts 4, `font-variant-position`](https://drafts.csswg.org/css-fonts-4/#font-variant-position-prop)
public enum FontVariantPosition: String, Sendable, Hashable, Codable, CaseIterable {
  case normal
  case sub
  case `super`
}
