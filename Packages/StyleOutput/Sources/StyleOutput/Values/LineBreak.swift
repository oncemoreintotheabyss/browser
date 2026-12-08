/// The computed value of `line-break`: how strict line breaking is. Each
/// raw value is the CSS keyword, which is also the JSON form.
///
/// [CSS Text 3, section 5.3](https://drafts.csswg.org/css-text-3/#line-break-property)
public enum LineBreak: String, Sendable, Hashable, Codable, CaseIterable {
  case anywhere
  case auto
  case loose
  case normal
  case strict
}
