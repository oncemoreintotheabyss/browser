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

  /// Whether the document is in quirks mode, which Layout's quirks need.
  /// Limited-quirks mode has none of them, so it is false then.
  public var isQuirksMode: Bool

  public init(
    tree: StyledTree,
    images: [ImageIdentifier: CGImage] = [:],
    isQuirksMode: Bool = false
  ) {
    self.tree = tree
    self.images = images
    self.isQuirksMode = isQuirksMode
  }
}
