/// The computed value of `visibility`. Each raw value is the CSS keyword,
/// which is also the JSON form.
///
/// [CSS Display 4, section 4](https://drafts.csswg.org/css-display-4/#visibility)
public enum Visibility: String, Sendable, Hashable, Codable, CaseIterable {
  case collapse
  case hidden
  case visible
}
