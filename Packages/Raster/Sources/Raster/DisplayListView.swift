import DisplayList
import SwiftUI

/// A view that shows a display list, drawn at the scale of the display it
/// is on.
///
/// The view takes up exactly `size` points, one point per CSS pixel. It
/// draws the whole list again whenever its inputs or the display scale
/// change, on the main actor: fine for a page that fits on screen, and a
/// starting point, not the end, for one that scrolls.
public struct DisplayListView: View {
  @Environment(\.displayScale) private var displayScale

  private let displayList: DisplayList
  private let size: DisplayList::Size
  private let resources: RasterResources
  private let rasterizer: any Rasterizer

  /// Creates a view of a display list.
  ///
  /// - Parameters:
  ///   - displayList: The commands to draw.
  ///   - size: The size of the surface, and of the view, in CSS pixels.
  ///   - resources: The images and fonts the list names by identifier.
  ///   - rasterizer: The backend to draw with.
  public init(
    _ displayList: DisplayList,
    size: DisplayList::Size,
    resources: RasterResources = RasterResources(),
    rasterizer: any Rasterizer = CoreGraphicsRasterizer()
  ) {
    self.displayList = displayList
    self.size = size
    self.resources = resources
    self.rasterizer = rasterizer
  }

  public var body: some View {
    ZStack {
      if let image {
        Image(decorative: image, scale: displayScale)
      }
    }
    .frame(width: size.width, height: size.height)
  }

  /// The list drawn for the current display.
  private var image: CGImage? {
    Self.draw(displayList, size: size, scale: displayScale, resources: resources, with: rasterizer)
  }

  /// The list drawn as an image, or nil when it cannot be drawn (a surface
  /// with no pixels, for one). The view is then empty but keeps its size.
  static func draw(
    _ displayList: DisplayList,
    size: DisplayList::Size,
    scale: Double,
    resources: RasterResources,
    with rasterizer: any Rasterizer
  ) -> CGImage? {
    let bitmap = try? rasterizer.render(displayList, size: size, scale: scale, resources: resources)
    return try? bitmap?.makeImage()
  }
}
