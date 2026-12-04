/// The color space a ``Color``'s components are measured in.
///
/// Only sRGB exists today. Wide gamut spaces (Display P3 first) are added as
/// new cases; a consumer that meets a case it cannot draw converts it or
/// falls back, it does not fail.
public enum ColorSpace: String, Sendable, Hashable, Codable {
  /// IEC 61966-2-1 sRGB, with its non-linear transfer function: what CSS
  /// `rgb()`, hex colors, and named colors mean.
  case srgb
}
