import DisplayList
import Foundation
import Raster
import RenderPage

/// Renders the pages of reference tests, each reference once.
struct ReftestRenderer {
  private let pipeline = PagePipeline(viewport: Size(width: 800, height: 600))
  private var rendered: [URL: Bitmap] = [:]

  /// Whether the test renders as its matches do, within its fuzziness, and
  /// unlike its mismatches. A page that cannot be rendered fails it.
  mutating func passes(_ test: Reftest) async -> Bool {
    guard let page = await render(test.file) else { return false }
    for reference in test.matches {
      guard let expected = await render(reference), isSame(page, expected, test) else {
        return false
      }
    }
    for reference in test.mismatches {
      guard let unexpected = await render(reference), !isSame(page, unexpected, test) else {
        return false
      }
    }
    return true
  }

  private func isSame(_ page: Bitmap, _ reference: Bitmap, _ test: Reftest) -> Bool {
    guard page.width == reference.width, page.height == reference.height else { return false }
    let differing = ReferenceImage.differingPixels(
      page, reference, channelTolerance: test.maximumDifference)
    return differing <= test.maximumPixels
  }

  private mutating func render(_ file: URL) async -> Bitmap? {
    if let known = rendered[file] { return known }
    guard let tree = try? await pipeline.styledTree(ofHTMLFile: file),
      let bitmap = try? pipeline.bitmap(of: tree)
    else { return nil }
    rendered[file] = bitmap
    return bitmap
  }
}
