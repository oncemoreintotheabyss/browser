import CoreGraphics
import DisplayList
import Foundation

/// What a display list refers to by identifier but does not hold: decoded
/// images and the data of fonts that are not installed on the system.
///
/// A command that names an identifier missing from here draws nothing.
public struct RasterResources: Sendable {
  /// Decoded images, by the identifier `drawImage` commands use.
  public var images: [ImageIdentifier: CGImage]

  /// Font files (TrueType or OpenType, one face each), by the identifier
  /// `FontSource.loaded` uses.
  public var fonts: [FontIdentifier: Data]

  /// Creates a table of resources. Empty unless given any.
  public init(images: [ImageIdentifier: CGImage] = [:], fonts: [FontIdentifier: Data] = [:]) {
    self.images = images
    self.fonts = fonts
  }
}
