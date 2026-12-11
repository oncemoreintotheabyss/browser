import DocumentLoader
import Foundation
import Images
import WebURL

/// The document HTML makes for a navigation to an image: `html`, `head`, and `body`, with an
/// `img` whose `src` is the image's own URL, which then loads like any other image.
///
/// https://html.spec.whatwg.org/multipage/document-lifecycle.html#read-media
enum ImageDocument {
  /// The response to parse in place of `response`, an image this engine can show, or nil when
  /// its bytes are not one of the image types it decodes (an SVG, a TIFF), which stays a file.
  static func response(showing response: TransportResponse) -> TransportResponse? {
    guard ImageSniffer().matchImageTypePattern(response.body) != nil else { return nil }

    let source = escaped(response.url.serialized)
    let title = escaped(title(of: response))
    let html = """
      <!DOCTYPE html><html><head><title>\(title)</title><style>\(style)</style></head>\
      <body><img src="\(source)"></body></html>
      """
    var document = response
    document.contentType = "text/html;charset=utf-8"
    document.body = Array(html.utf8)
    return document
  }

  /// How the image sits in the window: centered along the top with no margin, scaled down
  /// to fit the window (keeping its shape) when it is bigger, and never scaled up. The
  /// standard leaves this to the browser; it is what other browsers do.
  private static let style =
    "body{margin:0}img{display:block;margin:0 auto;max-width:100%;max-height:100vh}"

  /// The image's size and file name, as in "1300×400 photo.jpg"; just the name when the
  /// size can't be read.
  private static func title(of response: TransportResponse) -> String {
    let name = fileName(of: response.url)
    let reader = IncrementalImageDecoder()
    reader.update(Data(response.body), isFinal: true)
    guard let dimensions = reader.metadata?.naturalDimensions() else { return name }
    return "\(dimensions.width)×\(dimensions.height) \(name)"
  }

  /// The last segment of the URL's path, percent-decoded: what browsers title an image
  /// document by.
  private static func fileName(of url: WebURL) -> String {
    let path = url.path.serialized
    let last = path.split(separator: "/").last.map(String.init) ?? path
    return last.removingPercentEncoding ?? last
  }

  /// `text` safe inside a double-quoted attribute value or an element's text.
  private static func escaped(_ text: String) -> String {
    text
      .replacing("&", with: "&amp;")
      .replacing("\"", with: "&quot;")
      .replacing("<", with: "&lt;")
  }
}
