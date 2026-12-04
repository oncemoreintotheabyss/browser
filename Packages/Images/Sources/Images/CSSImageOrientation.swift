/// The CSS `image-orientation` property's values
/// (https://drafts.csswg.org/css-images-3/#the-image-orientation).
///
/// CSS has `none` ignored for an image that is not same-origin with the
/// document; that is the caller's decision, since this package does not know
/// origins.
public enum CSSImageOrientation: Sendable, Hashable {
  /// `from-image`, the initial value: the EXIF orientation is applied.
  case fromImage
  /// `none`: the pixels are shown as stored.
  case none
}
