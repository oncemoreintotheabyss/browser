/// A CSS generic font family: a keyword that stands for whichever installed
/// family the user agent chooses for that role.
///
/// The raw value is the CSS keyword. See
/// <https://drafts.csswg.org/css-fonts-4/#generic-font-families>.
public enum GenericFontFamily: String, Sendable, Hashable, CaseIterable {
  case cursive
  case emoji
  case fantasy
  case math
  case monospace
  case sansSerif = "sans-serif"
  case serif
  case systemUI = "system-ui"
  case uiMonospace = "ui-monospace"
  case uiRounded = "ui-rounded"
  case uiSansSerif = "ui-sans-serif"
  case uiSerif = "ui-serif"
}
