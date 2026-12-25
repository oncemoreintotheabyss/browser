/// The computed value of `font-variant-caps`: which capital-letter glyphs to use. Each raw
/// value is the CSS keyword, which is also the JSON form. Typesetting does not apply it yet.
///
/// [CSS Fonts 4, `font-variant-caps`](https://drafts.csswg.org/css-fonts-4/#font-variant-caps-prop)
public enum FontVariantCaps: String, Sendable, Hashable, Codable, CaseIterable {
  case normal
  case smallCaps = "small-caps"
  case allSmallCaps = "all-small-caps"
  case petiteCaps = "petite-caps"
  case allPetiteCaps = "all-petite-caps"
  case unicase
  case titlingCaps = "titling-caps"
}
