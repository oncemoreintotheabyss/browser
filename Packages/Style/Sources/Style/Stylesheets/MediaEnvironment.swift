/// What media queries are evaluated against: the viewport and the device.
///
/// The viewport size and the preferred color scheme vary. Everything else
/// is a fixed answer for a color screen with a fine pointer that can
/// hover, which is what this browser runs on: see `MediaFeature` for each
/// feature's value.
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

  /// The color scheme the user prefers, from the system's appearance:
  /// `prefers-color-scheme`, and which scheme an element that supports
  /// both uses.
  public var preferredColorScheme: ColorScheme

  /// Whether scripts run in the document: `scripting`. None by default, for
  /// a document styled without running its scripts.
  public var scripting: MediaScripting

  public init(
    width: Double,
    height: Double,
    resolution: Double = 1,
    initialFontSize: Double = 16,
    preferredColorScheme: ColorScheme = .light,
    scripting: MediaScripting = .none
  ) {
    self.width = width
    self.height = height
    self.resolution = resolution
    self.initialFontSize = initialFontSize
    self.preferredColorScheme = preferredColorScheme
    self.scripting = scripting
  }
}
