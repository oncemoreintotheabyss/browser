/// The computed value of `-webkit-box-orient`: which way a `-webkit-box`
/// lays its children out. Each raw value is the CSS keyword, which is also
/// the JSON form.
///
/// The [Compatibility Standard, section 3.4.4](https://compat.spec.whatwg.org/#propdef--webkit-box-orient)
/// makes it a name for `flex-direction`, and says that is known not to be
/// web compatible; `-webkit-line-clamp` needs it as its own property.
public enum WebKitBoxOrient: String, Sendable, Hashable, Codable, CaseIterable {
  case blockAxis = "block-axis"
  case horizontal
  case inlineAxis = "inline-axis"
  case vertical
}
