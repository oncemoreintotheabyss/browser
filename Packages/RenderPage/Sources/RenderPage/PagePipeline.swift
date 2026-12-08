import DisplayList
import DocumentLoader
import Foundation
import Layout
import Paint
import Raster
import Style
import StyleOutput
import Typesetting
import WebURL

/// The stages of the rendering pipeline after style, run one after another
/// for one viewport: layout with the system's fonts, paint, raster.
public struct PagePipeline: Sendable {
  /// The viewport, which is also the size of the picture, in CSS pixels.
  public var viewport: Size

  /// Device pixels per CSS pixel.
  public var scale: Double

  public init(viewport: Size, scale: Double = 1) {
    self.viewport = viewport
    self.scale = scale
  }

  /// Parses an HTML file, sniffing its encoding as a local file's, and
  /// styles it for the viewport with the user agent style sheet, the
  /// page's own `style` elements, and the stylesheets it links to and
  /// imports, read from the file system; font-relative units use the
  /// system's font metrics.
  public func styledTree(ofHTMLFile url: URL) async throws -> StyledTree {
    guard let webURL = WebURL(url.absoluteURL.absoluteString) else {
      throw RenderError.unreadableFile(url.path(percentEncoded: false))
    }
    let response = TransportResponse(
      url: webURL,
      contentType: nil,
      body: Array(try Data(contentsOf: url))
    )
    let loaded = try DocumentLoader().document(from: response, isLocal: true)
    let environment = MediaEnvironment(width: viewport.width, height: viewport.height)
    let loader = FileStylesheetLoader(documentURL: webURL, documentEncoding: loaded.encoding)
    return await StyleResolver.styleDocument(
      loaded.tree.dom,
      document: loaded.document,
      environment: environment,
      textMeasurer: TextMeasurer(),
      loader: loader
    ).tree
  }

  /// Lays out a styled tree in the viewport, measuring text with the
  /// system's fonts.
  public func fragmentTree(for styledTree: StyledTree) -> FragmentTree {
    DocumentLayout(viewport: viewport, textMeasurer: TextMeasurer()).fragmentTree(for: styledTree)
  }

  /// Paints a fragment tree laid out from `styledTree`.
  public func displayList(for fragmentTree: FragmentTree, styledTree: StyledTree) -> DisplayList {
    DocumentPainter(styledTree: styledTree, scale: scale).displayList(for: fragmentTree)
  }

  /// Draws a display list into a bitmap of the viewport.
  public func bitmap(of displayList: DisplayList) throws -> Bitmap {
    try CoreGraphicsRasterizer().render(displayList, size: viewport, scale: scale)
  }

  /// Every stage from a styled tree to a bitmap.
  public func bitmap(of styledTree: StyledTree) throws -> Bitmap {
    try bitmap(of: displayList(for: fragmentTree(for: styledTree), styledTree: styledTree))
  }

  /// The PNG of the page read from `input`, running the stages after the
  /// one the input came from.
  public func png(of input: RenderOptions.Input) async throws -> Data {
    try PNGEncoder().encode(bitmap(of: await displayList(of: input)))
  }

  private func displayList(of input: RenderOptions.Input) async throws -> DisplayList {
    switch input {
    case .html(let url):
      let styledTree = try await styledTree(ofHTMLFile: url)
      return displayList(for: fragmentTree(for: styledTree), styledTree: styledTree)
    case .displayList(let url):
      return try Self.decode(DisplayList.self, from: url)
    case .fragmentTree(let url, let styledTreeURL):
      let styledTree = try Self.decode(StyledTree.self, from: styledTreeURL)
      return displayList(for: try Self.decode(FragmentTree.self, from: url), styledTree: styledTree)
    case .styledTree(let url):
      let styledTree = try Self.decode(StyledTree.self, from: url)
      return displayList(for: fragmentTree(for: styledTree), styledTree: styledTree)
    }
  }

  private static func decode<Value: Decodable>(_ type: Value.Type, from url: URL) throws -> Value {
    try JSONDecoder().decode(type, from: Data(contentsOf: url))
  }
}
