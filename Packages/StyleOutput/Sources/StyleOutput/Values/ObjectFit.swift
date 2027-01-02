/// The computed value of `object-fit`: how a replaced element's content is
/// sized in its content box. Each raw value is the CSS text, which is also
/// the JSON form.
///
/// [CSS Images 4, section 5.1](https://drafts.csswg.org/css-images-4/#the-object-fit)
public enum ObjectFit: String, Sendable, Hashable, Codable, CaseIterable {
  /// As large as fits in the box, keeping its ratio.
  case contain
  /// As small as fills the box, keeping its ratio.
  case cover
  /// As `none` or as `cover`, whichever is smaller.
  case coverScaleDown = "cover scale-down"
  /// The size of the box.
  case fill
  /// Its natural size.
  case none
  /// As `none` or as `contain`, whichever is smaller.
  case scaleDown = "scale-down"
}
