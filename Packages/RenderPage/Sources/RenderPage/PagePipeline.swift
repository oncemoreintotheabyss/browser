import CoreGraphics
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

  /// Whether the page is parsed and styled as scripted, one value for both
  /// the parser (`noscript`) and the `scripting` media feature (`noscript`
  /// hidden, `canvas` replaced). Enabled, as web-platform-tests pages and
  /// the app expect, though no script runs here.
  static let scripting = MediaScripting.enabled

  /// The files a page's stylesheets and images may be read from.
  private let readableFiles: ReadableFiles

  /// A pipeline for `viewport` at `scale`. When `readableFolders` is given, a page's
  /// stylesheets and images are read only from files inside those folders, and any other is
  /// treated as missing; otherwise from any local file.
  public init(viewport: Size, scale: Double = 1, readableFolders: [URL]? = nil) {
    self.viewport = viewport
    self.scale = scale
    readableFiles = ReadableFiles(folders: readableFolders)
  }

  /// Parses an HTML file, sniffing its encoding as a local file's, and
  /// styles it for the viewport with the user agent style sheet, the
  /// page's own `style` elements, and the stylesheets it links to and
  /// imports, read from the file system; font-relative units use the
  /// system's font metrics.
  public func styledTree(ofHTMLFile url: URL) async throws -> StyledTree {
    try await styledPage(ofHTMLFile: url).tree
  }

  /// ``styledTree(ofHTMLFile:)`` with the page's images: each `img`
  /// element's `src` read from the file it names, relative to the page
  /// (see `LocalImages`), and the decoded images by the numbers the tree
  /// gives them.
  public func styledPage(ofHTMLFile url: URL) async throws -> StyledPage {
    guard let webURL = WebURL(url.absoluteURL.absoluteString) else {
      throw RenderError.unreadableFile(url.path(percentEncoded: false))
    }
    let response = TransportResponse(
      url: webURL,
      contentType: LocalFileContentType.of(url),
      body: Array(try Data(contentsOf: url))
    )
    let documentLoader = DocumentLoader(isScriptingEnabled: Self.scripting != .none)
    let loaded = try documentLoader.document(from: response, isLocal: true)
    let environment = MediaEnvironment(
      width: viewport.width, height: viewport.height, scripting: Self.scripting)
    let loader = FileStylesheetLoader(
      documentURL: webURL, documentEncoding: loaded.encoding, readableFiles: readableFiles)
    var styled = await StyleResolver.styleDocument(
      loaded.tree.dom,
      document: loaded.document,
      environment: environment,
      textMeasurer: TextMeasurer(),
      loader: loader
    )
    let localImages = LocalImages(base: webURL, readableFiles: readableFiles)
    let images = localImages.load(into: &styled, dom: loaded.tree.dom)
    let isQuirksMode = loaded.tree.dom.mode(of: loaded.document) == .quirks
    return StyledPage(tree: styled.tree, images: images, isQuirksMode: isQuirksMode)
  }

  /// Lays out a styled tree in the viewport, measuring text with the
  /// system's fonts, in quirks mode when `isQuirksMode`. A styled tree
  /// read from a file does not say its document's mode, so it is laid out
  /// in no-quirks mode.
  public func fragmentTree(for styledTree: StyledTree, isQuirksMode: Bool = false) -> FragmentTree {
    let layout = DocumentLayout(
      viewport: viewport,
      textMeasurer: TextMeasurer(),
      isQuirksMode: isQuirksMode
    )
    return layout.fragmentTree(for: styledTree)
  }

  /// Paints a fragment tree laid out from `styledTree`.
  public func displayList(for fragmentTree: FragmentTree, styledTree: StyledTree) -> DisplayList {
    DocumentPainter(styledTree: styledTree, scale: scale).displayList(for: fragmentTree)
  }

  /// Draws a display list into a bitmap of the viewport, with the images
  /// its `drawImage` commands name.
  public func bitmap(
    of displayList: DisplayList,
    images: [ImageIdentifier: CGImage] = [:]
  ) throws -> Bitmap {
    try CoreGraphicsRasterizer().render(
      displayList, size: viewport, scale: scale, resources: RasterResources(images: images))
  }

  /// Every stage from a styled tree to a bitmap.
  public func bitmap(of styledTree: StyledTree) throws -> Bitmap {
    try bitmap(of: displayList(for: fragmentTree(for: styledTree), styledTree: styledTree))
  }

  /// Every stage from a styled page to a bitmap: laid out in its
  /// document's mode, and drawn with its images.
  public func bitmap(of page: StyledPage) throws -> Bitmap {
    let fragments = fragmentTree(for: page.tree, isQuirksMode: page.isQuirksMode)
    let list = displayList(for: fragments, styledTree: page.tree)
    return try bitmap(of: list, images: page.images)
  }

  /// The PNG of the page read from `input`, running the stages after the
  /// one the input came from.
  public func png(of input: RenderOptions.Input) async throws -> Data {
    if case .html(let url) = input {
      return try PNGEncoder().encode(bitmap(of: await styledPage(ofHTMLFile: url)))
    }
    return try PNGEncoder().encode(bitmap(of: await displayList(of: input)))
  }

  /// The display list of an input: a file holds it, or the trees it is
  /// painted from. Only HTML carries images; `png(of:)` draws those itself.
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
