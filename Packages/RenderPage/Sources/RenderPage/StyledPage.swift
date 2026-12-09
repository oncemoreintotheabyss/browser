import CoreGraphics
import DisplayList
import StyleOutput

/// A styled page and the decoded images its replaced elements name, for
/// Raster.
public struct StyledPage: Sendable {
  /// What Layout lays out.
  public var tree: StyledTree

  /// The images, by the number each `ReplacedContent.image` gives.
  public var images: [ImageIdentifier: CGImage]

  public init(tree: StyledTree, images: [ImageIdentifier: CGImage] = [:]) {
    self.tree = tree
    self.images = images
  }
}
