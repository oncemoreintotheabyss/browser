/// The computed value of `word-break`. The legacy `break-word` is not a
/// case: Style maps it to `overflow-wrap: anywhere`. Each raw value is the
/// CSS keyword, which is also the JSON form.
///
/// [CSS Text 3, section 5.2](https://drafts.csswg.org/css-text-3/#word-break-property)
public enum WordBreak: String, Sendable, Hashable, Codable, CaseIterable {
  case breakAll = "break-all"
  case keepAll = "keep-all"
  case normal
}
