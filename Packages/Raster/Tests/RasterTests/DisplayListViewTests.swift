import DisplayList
import Raster
import SwiftUI
import Testing

@MainActor
@Suite struct DisplayListViewTests {
  let displayList = DisplayList(commands: [
    .fill(left: 0, top: 0, width: 20, height: 10, color: .white),
    .fill(left: 5, top: 0, width: 10, height: 10, color: .red),
  ])
  let size = DisplayList::Size(width: 20, height: 10)

  @Test func showsTheListAtTheDisplayScale() throws {
    let renderer = ImageRenderer(content: DisplayListView(displayList, size: size))
    renderer.scale = 2

    let image = try #require(renderer.cgImage)
    let bitmap = try PNGFile.bitmap(of: image, scale: 2)

    #expect(bitmap.width == 40)
    #expect(bitmap.height == 20)
    #expect(bitmap.isFilled(with: .red, columns: 10..<30, rows: 0..<20))
    #expect(bitmap.isFilled(with: .white, columns: 0..<10, rows: 0..<20))
    #expect(bitmap.isFilled(with: .white, columns: 30..<40, rows: 0..<20))
  }

  @Test func keepsItsSizeWhenTheListCannotBeDrawn() throws {
    let view = DisplayListView(displayList, size: size, rasterizer: FailingRasterizer())
    let renderer = ImageRenderer(content: view)
    renderer.scale = 1

    let image = try #require(renderer.cgImage)

    #expect(image.width == 20)
    #expect(image.height == 10)
  }
}

/// A backend that cannot draw anything.
struct FailingRasterizer: Rasterizer {
  func render(
    _ displayList: DisplayList,
    size: DisplayList::Size,
    scale: Double,
    resources: RasterResources
  ) throws -> Bitmap {
    throw RasterError.invalidSurface(width: 0, height: 0)
  }
}
