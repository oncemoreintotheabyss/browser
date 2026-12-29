/// The computed value of `math-style`: whether math is laid out to keep its
/// logical height small. Each raw value is the CSS keyword, which is also
/// the JSON form. Nothing lays out math yet.
///
/// [MathML Core](https://w3c.github.io/mathml-core/#propdef-math-style)
public enum MathStyle: String, Sendable, Hashable, Codable, CaseIterable {
  case compact
  case normal
}
