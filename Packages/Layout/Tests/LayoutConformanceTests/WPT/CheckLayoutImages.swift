import DOM
import Foundation
import Images
import Style
import StyleOutput

/// The images of a check-layout page, read from the suite's checkout for their natural sizes.
///
/// Each `img` element's `src` is resolved against the page's file, and against the suite's root
/// when it starts with `/`. A file that is missing or does not decode leaves the element as an
/// image that has not loaded. Other URLs, `data:` among them, are not read.
struct CheckLayoutImages {
  /// The page, which `src` is relative to.
  let file: URL
  /// The folder a `src` starting with `/` is relative to.
  let suiteRoot: URL

  /// Marks `styled`'s `img` elements replaced, with their natural sizes when their files load.
  func load(into styled: inout StyledDocument, dom: DOMTree) {
    var contents: [NodeID: ReplacedContent] = [:]
    for element in styled.imageElements(in: dom) {
      guard let source = dom.attribute("src", of: element),
        let decoded = decode(source)
      else { continue }
      contents[element] = ReplacedContent(
        image: UInt64(contents.count + 1),
        naturalWidth: Double(decoded.naturalDimensions.width),
        naturalHeight: Double(decoded.naturalDimensions.height),
        pixelWidth: Double(decoded.image.width),
        pixelHeight: Double(decoded.image.height)
      )
    }
    styled.markImages(in: dom) { contents[$0] ?? ReplacedContent() }
  }

  private func decode(_ source: String) -> DecodedImage? {
    let url =
      source.hasPrefix("/")
      ? suiteRoot.appending(path: String(source.dropFirst()))
      : URL(string: source, relativeTo: file)
    guard let url, url.isFileURL, let data = try? Data(contentsOf: url) else { return nil }
    return try? ImageDecoder().decode(data)
  }
}
