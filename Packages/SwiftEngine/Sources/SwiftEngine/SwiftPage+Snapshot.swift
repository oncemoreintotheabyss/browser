import CoreGraphics
import DisplayList
import Raster

extension SwiftPage {
  /// The rendered page's display list drawn for `region`, off the main
  /// actor, at the scale that makes it `width` pixels wide. Draws from the
  /// rendering itself, so it works for a page in no view.
  func snapshot(of region: CGRect, width: Double) async -> CGImage? {
    guard let rendered, region.width > 0, region.height > 0, width >= 1 else { return nil }

    return await Self.draw(
      rendered.displayList,
      region: region,
      scale: width / region.width,
      resources: RasterResources(images: rendered.images)
    )
  }

  /// The list moved so the region's top-left is the surface's, drawn on a
  /// surface the region's size; nil when it cannot be drawn.
  @concurrent
  private static func draw(
    _ displayList: DisplayList,
    region: CGRect,
    scale: Double,
    resources: RasterResources
  ) async -> CGImage? {
    let move = AffineTransform(
      scaleX: 1, shearY: 0, shearX: 0, scaleY: 1,
      translationX: -region.minX, translationY: -region.minY)
    let moved = DisplayList(
      commands: [.pushTransform(transform: move)] + displayList.commands + [.popTransform])
    let size = Size(width: region.width, height: region.height)
    let bitmap = try? CoreGraphicsRasterizer().render(
      moved, size: size, scale: scale, resources: resources)
    return try? bitmap?.makeImage()
  }
}
