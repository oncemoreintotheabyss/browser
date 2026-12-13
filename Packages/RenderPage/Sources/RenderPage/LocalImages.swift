import CoreGraphics
import DOM
import DisplayList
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
    var files = LocalImageFiles()
    var contents: [NodeID: ReplacedContent] = [:]
    for element in styled.imageElements(in: dom) {
      guard let source = dom.attribute(localName: "src", namespace: nil, of: element),
        let url = WebURL(source, base: base)
      else { continue }
      contents[element] = files.content(at: url)
    }
    styled.markImages(in: dom) { contents[$0] ?? ReplacedContent() }
    return files.images
  }
}
