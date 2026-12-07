import CoreGraphics
import DOM
import DisplayList
import Foundation
import Images
import Style
import StyleOutput
import WebURL

/// The images of a page read from local files, for `render-page`.
///
/// Each `img` element's `src` is resolved against the page's URL by the URL
/// standard and read only when it names a file; anything else (a network
/// URL, a missing or undecodable file) leaves the element replaced but not
/// loaded, sized by its attributes. Each file is decoded once, with
/// `Images`, and gets the next image number from 1 in tree order.
struct LocalImages {
  /// The page's own URL, which `src` is relative to.
  let base: WebURL

  /// Marks `styled`'s `img` elements replaced with what their files hold,
  /// and answers the decoded images by the numbers the tree now names.
  func load(into styled: inout StyledDocument, dom: DOMTree) -> [ImageIdentifier: CGImage] {
    var images: [ImageIdentifier: CGImage] = [:]
    var bySource: [String: ReplacedContent] = [:]
    var contents: [NodeID: ReplacedContent] = [:]
    for element in styled.imageElements(in: dom) {
      guard let source = dom.attribute(localName: "src", namespace: nil, of: element),
        let url = WebURL(source, base: base)
      else { continue }
      let address = url.attributes.href
      if let known = bySource[address] {
        contents[element] = known
        continue
      }
      guard let decoded = decode(url) else { continue }
      let identifier = UInt64(images.count + 1)
      images[ImageIdentifier(rawValue: identifier)] = decoded.image
      let content = Self.content(of: decoded, identifier: identifier)
      bySource[address] = content
      contents[element] = content
    }
    styled.markImages(in: dom) { contents[$0] ?? ReplacedContent() }
    return images
  }

  private func decode(_ url: WebURL) -> DecodedImage? {
    guard url.scheme == "file", let fileURL = URL(string: url.attributes.href),
      let data = try? Data(contentsOf: fileURL)
    else { return nil }
    return try? ImageDecoder().decode(data)
  }

  /// What the tree records of a decoded image: its natural size (EXIF
  /// density and orientation applied) and its size in pixels.
  static func content(of decoded: DecodedImage, identifier: UInt64) -> ReplacedContent {
    ReplacedContent(
      image: identifier,
      naturalWidth: Double(decoded.naturalDimensions.width),
      naturalHeight: Double(decoded.naturalDimensions.height),
      pixelWidth: Double(decoded.image.width),
      pixelHeight: Double(decoded.image.height)
    )
  }
}
