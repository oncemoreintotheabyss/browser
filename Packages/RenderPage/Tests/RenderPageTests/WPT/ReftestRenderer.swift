import DisplayList
import Foundation
import Raster
import RenderPage

/// Renders the pages of reference tests, each reference once, with their images and in their
/// document's mode, as `render-page --html` renders a page. Stylesheets and images are read
/// only from the folders the package fetched: the shared suite cache may hold others because
/// another package fetched them, and a ratchet must give the same result on every machine.
struct ReftestRenderer {
  private let pipeline = PagePipeline(
    viewport: Size(width: 800, height: 600),
    readableFolders: ReftestConformanceTests.fetchedFolders.map {
      ReftestConformanceTests.suiteRoot.appending(path: $0)
    })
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
    guard let page = try? await pipeline.styledPage(ofHTMLFile: file),
      let bitmap = await Self.onDeepStack({ [pipeline] in try? pipeline.bitmap(of: page) })
    else { return nil }
    rendered[file] = bitmap
    return bitmap
  }

  /// The value of `work`, run on a thread of its own with a 64 MB stack.
  /// Layout recurses once per level of the page, and in a debug build a
  /// few dozen levels of flex and block boxes overflow the 512 KB stack of
  /// a Swift concurrency thread, as `SwiftEngine`'s `DeepStackThread` says.
  private static func onDeepStack<Value: Sendable>(
    _ work: @escaping @Sendable () -> Value
  ) async -> Value {
    await withCheckedContinuation { continuation in
      let thread = Thread { continuation.resume(returning: work()) }
      thread.stackSize = 64 << 20
      thread.start()
    }
  }
}
