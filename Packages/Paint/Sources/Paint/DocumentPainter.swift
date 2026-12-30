import DisplayList
import Layout
import StyleOutput

/// Turns a laid-out document into a display list: what to draw, in what
/// order, where, and in what color.
///
/// The order is CSS 2's painting order
/// ([appendix E](https://drafts.csswg.org/css2/#elaborate-stacking-contexts)):
/// the canvas, then the root stacking context, then each stacking context
/// inside it by `z-index`. See `AGENT.md` for what is painted and what is
/// not yet.
public struct DocumentPainter: Sendable {
  /// The styled tree the fragment tree was laid out from. Every fragment's
  /// `node` names one of its nodes, whose computed style says how to paint
  /// the fragment.
  public var styledTree: StyledTree

  /// The color of the canvas where neither the root element nor the body
  /// gives it a background: CSS's `Canvas` system color, white in a light
  /// color scheme.
  public var canvasColor: Color

  /// Device pixels per CSS pixel on the surface the list will be drawn on.
  /// The edges of backgrounds, borders, and clips are rounded to whole
  /// device pixels, and so are text baselines.
  public var scale: Double

  /// What turns the text of text fragments into glyphs.
  public var textShaper: any GlyphRunShaping

  /// Selected text, highlighted behind the text, or nil for none.
  public var selection: TextSelectionHighlight?

  /// Creates a painter for the fragment trees of one styled tree.
  public init(
    styledTree: StyledTree,
    textShaper: any GlyphRunShaping = SystemGlyphRunShaper(),
    canvasColor: Color = .white,
    scale: Double = 1,
    selection: TextSelectionHighlight? = nil
  ) {
    self.styledTree = styledTree
    self.textShaper = textShaper
    self.canvasColor = canvasColor
    self.scale = scale
    self.selection = selection
  }

  /// The display list that draws a fragment tree.
  ///
  /// `zoom` is applied to the styled tree first (``StyleOutput/StyledTree/zoomed()``), as Layout
  /// applied it, so everything here works with used lengths.
  public func displayList(for fragmentTree: FragmentTree) -> DisplayList {
    let styledTree = styledTree.zoomed()
    let canvas = CanvasBackground(styledTree: styledTree, root: fragmentTree.root)
    var displayList = DisplayList()
    let canvasArea = canvas.area(viewport: fragmentTree.viewport)
    displayList.append(.fillRectangle(rectangle: canvasArea, color: canvas.color ?? canvasColor))
    if let source = canvas.imageSource {
      let images = BackgroundImagePainter(
        styledTree: styledTree,
        style: styledTree.style(of: source.node),
        snapping: snapping,
        boxes: BackgroundBoxes(placed: source.placed, snapping: snapping),
        paintingArea: canvasArea
      )
      displayList.append(contentsOf: images.commands())
    }
    guard let root = fragmentTree.root else { return displayList }

    let builder = StackingContextBuilder(
      styledTree: styledTree, snapping: snapping,
      viewport: Rectangle(origin: Point(x: 0, y: 0), size: fragmentTree.viewport))
    let rootLayer = builder.rootLayer(for: root)
    var painter = LayerPainter(
      styledTree: styledTree,
      snapping: snapping,
      textShaper: textShaper,
      propagatedBackgrounds: canvas.propagatedFrom,
      selection: selection
    )
    painter.paint(rootLayer)
    displayList.append(contentsOf: painter.commands)
    return displayList
  }

  private var snapping: PixelSnapping { PixelSnapping(scale: scale) }
}
