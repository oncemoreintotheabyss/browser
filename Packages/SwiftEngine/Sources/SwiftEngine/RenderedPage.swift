import CoreGraphics
import DOM
import DisplayList
import DocumentLoader
import Layout
import Paint
import Style
import StyleOutput
import Typesetting
import WebURL

/// A loaded document styled, laid out, and painted for one viewport, and
/// what is needed to ask it where its links are.
///
/// Making one runs every stage after parsing, so it is made off the main
/// actor; it is plain data once made.
struct RenderedPage: Sendable {
  let styledDocument: StyledDocument
  let fragmentTree: FragmentTree

  /// What is drawn: the page, with the selection highlighted when it was
  /// painted with one (`painted(highlighting:)`).
  private(set) var displayList: DisplayList

  /// The size of the content in CSS pixels: the viewport's width, and the
  /// larger of the viewport's height and the content's.
  let contentSize: Size

  /// The page's text, for hit testing to a text position, selecting, and
  /// copying.
  let text: PageText

  let scale: Double

  /// The decoded images the display list's `drawImage` commands name, for
  /// Raster.
  let images: [ImageIdentifier: CGImage]

  /// Where the page opens scrolled when nothing else says, or nil for the top. Found when the
  /// page is made, off the main actor.
  let initialScrollPosition: Double?

  /// Where the page comes to rest when it is scrolled, or nil for anywhere. Found when the page
  /// is made too.
  let snapping: PageSnapping?

  private let hitTester: HitTester
  private let linkResolver: LinkResolver
  private let indicatedPartFinder: IndicatedPartFinder

  /// - Parameter authorStylesheets: The document's author stylesheets, as
  ///   `PagePreparation` loaded them; nil reads its `style` elements and
  ///   fetches nothing.
  /// - Parameter images: What the document's `img` and `object` elements
  ///   show, as `PagePreparation` loaded them; none by default, so each
  ///   `img` is an empty box sized by its attributes and each `object`
  ///   shows its fallback content.
  /// - Parameter policy: Which `style` elements and attributes apply; nil for all of them.
  init(
    document: LoadedDocument,
    authorStylesheets: [Stylesheet]? = nil,
    images: PageImages = PageImages(),
    policy: (any InlineStylePolicy)? = nil,
    viewport: Size,
    scale: Double,
    textMeasurer: any TextMeasuring = TextMeasurer()
  ) {
    // This engine runs pages' scripts (`PageScripting`), so `@media (scripting)` matches and
    // `noscript` is hidden.
    let environment = MediaEnvironment(
      width: viewport.width, height: viewport.height, resolution: scale, scripting: .enabled)
    let authorStylesheets =
      authorStylesheets
      ?? DocumentStylesheets.authorStylesheets(
        in: document.tree.dom, document: document.document, policy: policy)
    let resolver = StyleResolver(
      stylesheets: [.userAgentHTML] + authorStylesheets, environment: environment,
      textMeasurer: textMeasurer)
    var styled = TimingLog.measure("Style") {
      resolver.style(document.tree.dom, document: document.document, policy: policy)
    }
    styled.markImages(in: document.tree.dom) { images.content(of: $0) }
    styled.markObjects(in: document.tree.dom) { images.contents[$0] }
    styledDocument = styled
    self.images = images.decoded
    // Limited-quirks mode has none of Layout's quirks.
    let layout = DocumentLayout(
      viewport: viewport,
      textMeasurer: textMeasurer,
      isQuirksMode: document.tree.dom.mode(of: document.document) == .quirks
    )
    fragmentTree = TimingLog.measure("Layout") { layout.fragmentTree(for: styled.tree) }
    hitTester = HitTester(fragmentTree: fragmentTree)
    initialScrollPosition =
      InitialScrollTarget(fragmentTree: fragmentTree, styledTree: styled.tree).scrollPosition
    contentSize = Size(
      width: viewport.width,
      height: max(viewport.height, hitTester.contentHeight)
    )
    snapping =
      PageSnappingFinder(
        fragmentTree: fragmentTree, styledTree: styled.tree, contentHeight: contentSize.height
      ).snapping
    self.scale = scale
    displayList = DisplayList()
    let fragments = fragmentTree
    text = TimingLog.measure("Page text") {
      PageText(dom: document.tree.dom, styledDocument: styled, fragmentTree: fragments)
    }
    linkResolver = LinkResolver(
      tree: document.tree.dom,
      document: document.document,
      documentURL: document.url,
      cspList: (policy as? DocumentInlinePolicy)?.cspList
    )
    indicatedPartFinder = IndicatedPartFinder(tree: document.tree.dom, document: document.document)
    let start = ContinuousClock.now
    displayList = paint(highlighting: nil)
    TimingLog.log("Paint", since: start)
  }

  /// The page painted again with `selection` highlighted (or with nothing
  /// highlighted, for nil).
  func painted(highlighting selection: TextSelectionHighlight?) -> RenderedPage {
    var page = self
    page.displayList = paint(highlighting: selection)
    return page
  }

  private func paint(highlighting selection: TextSelectionHighlight?) -> DisplayList {
    // Paint fills the canvas over the larger of the viewport and the root's
    // border box; the page scrolls, so the canvas is the whole content.
    let canvas = FragmentTree(viewport: contentSize, root: fragmentTree.root)
    let painter = DocumentPainter(
      styledTree: styledDocument.tree, scale: scale, selection: selection)
    return painter.displayList(for: canvas)
  }

  /// Where to scroll for `fragment` (percent-encoded, without the `#`): the
  /// top of its indicated part, or nil when it indicates nothing or an
  /// element without a box. The top is not limited to how far the page can
  /// scroll.
  ///
  /// https://html.spec.whatwg.org/multipage/browsing-the-web.html#scroll-to-the-fragment-identifier
  func scrollPosition(forFragment fragment: String) -> Double? {
    switch indicatedPartFinder.indicatedPart(for: fragment) {
    case nil: return nil
    case .topOfTheDocument: return 0
    case .element(let element):
      let tree = indicatedPartFinder.tree
      let styledNodes = ([element] + tree.descendants(of: element)).compactMap {
        styledDocument.styledNode(for: $0)
      }
      return hitTester.top(ofAny: Set(styledNodes))
    }
  }

  /// The element at the top of the view when it is scrolled to `position`, and how far below
  /// the view's top it starts; nil at the top of the page, which needs no anchor. The element
  /// is the deepest under the middle of the view's top edge, so it moves with what the reader
  /// is looking at. A simplified form of CSS Scroll Anchoring's anchor node selection.
  ///
  /// https://drafts.csswg.org/css-scroll-anchoring/#anchor-node-selection
  func scrollAnchor(at position: Double, viewportWidth: Double) -> ScrollAnchor? {
    guard position > 0,
      let styledNode = hitTester.node(at: Point(x: viewportWidth / 2, y: position + 1))
    else { return nil }
    let node = styledDocument.node(for: styledNode)
    guard let top = top(of: node) else { return nil }
    return ScrollAnchor(node: node, offset: top - position)
  }

  /// Where to scroll so `anchor`'s element is as far below the view's top as it was; nil when
  /// it has no box here.
  func scrollPosition(keeping anchor: ScrollAnchor) -> Double? {
    top(of: anchor.node).map { $0 - anchor.offset }
  }

  private func top(of node: NodeID) -> Double? {
    styledDocument.styledNode(for: node).flatMap { hitTester.top(ofAny: [$0]) }
  }

  /// The address of the link under `point`, in the page's coordinates, or
  /// nil when there is no link there.
  /// The `download` attribute of the link at `point`, if it has one.
  func downloadName(at point: Point) -> String? {
    guard let styledNode = hitTester.node(at: point) else { return nil }
    return linkResolver.downloadName(from: styledDocument.node(for: styledNode))
  }

  func link(at point: Point) -> WebURL? {
    guard let styledNode = hitTester.node(at: point) else { return nil }
    return linkResolver.link(from: styledDocument.node(for: styledNode))
  }
}
