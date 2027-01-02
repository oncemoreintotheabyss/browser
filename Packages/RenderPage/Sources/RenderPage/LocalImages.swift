import CoreGraphics
import DOM
import DisplayList
import Style
import StyleOutput
import WebURL

/// The images of a page read from local files, for `render-page`.
///
/// Each `img` element's `src` and each `object` element's `data` is
/// resolved against the page's URL by the URL standard and read only when
/// it names a file. An `img` whose file is anything else (a network URL, a
/// missing or undecodable file) stays replaced but not loaded, sized by its
/// attributes; an `object` whose file is not an image keeps its fallback
/// content. The images its styles name (backgrounds) are read the same way,
/// each relative to the stylesheet that names it; one that does not load
/// draws nothing. Each file is decoded once, with `Images`, and gets the next
/// image number from 1, elements' first and then styles', in tree order.
struct LocalImages {
  /// The page's own URL, which `src`, `data`, and the URLs in its own styles
  /// are relative to.
  let base: WebURL

  /// The files that may be read; any other is treated as missing.
  var readableFiles = ReadableFiles(folders: nil)

  /// Marks `styled`'s `img` elements, and its `object` elements whose files
  /// are images, replaced with what their files hold, records what its
  /// styles' images hold, and answers the decoded images by the numbers the
  /// tree now names.
  func load(into styled: inout StyledDocument, dom: DOMTree) -> [ImageIdentifier: CGImage] {
    let images = Set(styled.imageElements(in: dom))
    let objects = Set(styled.objectElements(in: dom))
    var files = LocalImageFiles(readableFiles: readableFiles)
    var contents: [NodeID: ReplacedContent] = [:]
    for element in styled.nodes where images.contains(element) || objects.contains(element) {
      let attribute = images.contains(element) ? "src" : "data"
      guard let source = dom.attribute(localName: attribute, namespace: nil, of: element),
        let url = WebURL(source, base: base)
      else { continue }
      contents[element] = files.content(at: url)
    }
    styled.markImages(in: dom) { contents[$0] ?? ReplacedContent() }
    styled.markObjects(in: dom) { contents[$0] }
    for reference in styled.tree.imageReferences {
      let stylesheet = reference.baseURL.flatMap { WebURL($0) } ?? base
      guard let url = WebURL(reference.url, base: stylesheet), let content = files.content(at: url)
      else { continue }
      styled.tree.setImage(content, for: reference)
    }
    return files.images
  }
}
