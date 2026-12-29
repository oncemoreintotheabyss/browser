/// The computed value of `math-shift`: how high superscripts are shifted.
/// Each raw value is the CSS keyword, which is also the JSON form. Nothing
/// lays out math yet.
///
/// [MathML Core](https://w3c.github.io/mathml-core/#propdef-math-shift)
public enum MathShift: String, Sendable, Hashable, Codable, CaseIterable {
  case compact
  case normal
}
