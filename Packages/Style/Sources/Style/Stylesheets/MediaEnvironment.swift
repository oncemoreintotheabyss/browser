/// What media queries are evaluated against: the viewport and the device.
///
/// Only the viewport size varies so far. Everything else is a fixed answer
/// for a color screen with a fine pointer that can hover, which is what
/// this browser runs on: see `MediaFeature` for each feature's value.
public struct MediaEnvironment: Sendable, Hashable {
  /// The width of the viewport, in CSS pixels.
  public var width: Double

  /// The height of the viewport, in CSS pixels.
  public var height: Double

  /// Device pixels per CSS pixel.
  public var resolution: Double

  /// The initial value of `font-size`, which `em` and `rem` in a media
  /// query are relative to (CSS Values 4, section 6.1.1: "When used
  /// outside the context of an element (such as in media queries), the
  /// font-relative lengths units refer to the metrics corresponding to the
  /// initial values of the font and line-height properties").
  public var initialFontSize: Double

  public init(width: Double, height: Double, resolution: Double = 1, initialFontSize: Double = 16) {
    self.width = width
    self.height = height
    self.resolution = resolution
    self.initialFontSize = initialFontSize
  }
}
