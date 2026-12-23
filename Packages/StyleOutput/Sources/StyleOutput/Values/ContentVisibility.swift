/// The computed value of `content-visibility`. Each raw value is the CSS
/// keyword, which is also the JSON form.
///
/// [CSS Containment 2, section 4](https://drafts.csswg.org/css-contain-2/#content-visibility)
public enum ContentVisibility: String, Sendable, Hashable, Codable, CaseIterable {
  case auto
  case hidden
  case visible
}
