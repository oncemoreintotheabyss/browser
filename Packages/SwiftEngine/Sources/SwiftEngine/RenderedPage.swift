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
  let displayList: DisplayList

  /// The size of the content in CSS pixels: the viewport's width, and the
  /// larger of the viewport's height and the content's.
  let contentSize: Size

  private let hitTester: HitTester
  private let linkResolver: LinkResolver
  private let indicatedPartFinder: IndicatedPartFinder

  init(
    document: LoadedDocument,
    viewport: Size,
    scale: Double,
    textMeasurer: any TextMeasuring = TextMeasurer()
  ) {
    let environment = MediaEnvironment(
      width: viewport.width,
      height: viewport.height,
      resolution: scale
    )
    styledDocument = StyleResolver.styleDocument(
      document.tree.dom,
      document: document.document,
      environment: environment
    )
    let layout = DocumentLayout(viewport: viewport, textMeasurer: textMeasurer)
    fragmentTree = layout.fragmentTree(for: styledDocument.tree)
    hitTester = HitTester(fragmentTree: fragmentTree)
    contentSize = Size(
      width: viewport.width,
      height: max(viewport.height, hitTester.contentHeight)
    )
    // Paint fills the canvas over the larger of the viewport and the root's
    // border box; the page scrolls, so the canvas is the whole content.
    let canvas = FragmentTree(viewport: contentSize, root: fragmentTree.root)
    let painter = DocumentPainter(styledTree: styledDocument.tree, scale: scale)
    displayList = painter.displayList(for: canvas)
    linkResolver = LinkResolver(
      tree: document.tree.dom,
      document: document.document,
      documentURL: document.url
    )
    indicatedPartFinder = IndicatedPartFinder(tree: document.tree.dom, document: document.document)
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

  /// The address of the link under `point`, in the page's coordinates, or
  /// nil when there is no link there.
  func link(at point: Point) -> WebURL? {
    guard let styledNode = hitTester.node(at: point) else { return nil }
    return linkResolver.link(from: styledDocument.node(for: styledNode))
  }
}
