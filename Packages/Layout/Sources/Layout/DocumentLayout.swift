import DisplayList
import StyleOutput
import Typesetting

/// Lays out a document for a viewport.
///
///     let layout = DocumentLayout(
///       viewport: Size(width: 800, height: 600),
///       textMeasurer: TextMeasurer()
///     )
///     let fragments = layout.fragmentTree(for: styledTree)
public struct DocumentLayout: Sendable {
  /// The size of the viewport, in CSS pixels.
  public var viewport: Size

  /// What measures text: Typesetting's `TextMeasurer` for the system's
  /// fonts, or its `FixedWidthTextMeasurer` in tests.
  public var textMeasurer: any TextMeasuring

  /// Whether the document is in quirks mode, which turns on the layout
  /// quirks of the [Quirks Mode Standard](https://quirks.spec.whatwg.org/).
  /// Limited-quirks mode has none of them.
  public var isQuirksMode: Bool

  /// Creates a layout for a viewport of the given size, measuring text with
  /// `textMeasurer`, for a document in quirks mode or not.
  public init(viewport: Size, textMeasurer: any TextMeasuring, isQuirksMode: Bool = false) {
    self.viewport = viewport
    self.textMeasurer = textMeasurer
    self.isQuirksMode = isQuirksMode
  }

  /// Builds the box tree for a styled tree and lays it out.
  ///
  /// [CSS 2, section 10.1](https://drafts.csswg.org/css2/#containing-block-details):
  /// "The containing block in which the root element lives is a rectangle
  /// called the initial containing block. For continuous media, it has the
  /// dimensions of the viewport and is anchored at the canvas origin".
  ///
  /// `zoom` is applied to the tree first (``StyleOutput/StyledTree/zoomed()``), so everything
  /// here works with used lengths.
  public func fragmentTree(for computedTree: StyledTree) -> FragmentTree {
    let tree = computedTree.zoomed()
    guard let root = BoxTreeBuilder(tree: tree).build() else {
      return FragmentTree(viewport: viewport, root: nil)
    }
    let initialContainingBlock = ContainingBlock(
      width: viewport.width,
      height: viewport.height,
      direction: root.style.direction,
      quirkHeight: isQuirksMode ? viewport.height : nil
    )
    let blockLayout = BlockLayout(
      measurer: StyledTextMeasurer(measurer: textMeasurer), isQuirksMode: isQuirksMode)
    var floats = FloatContext()
    let laidOut = blockLayout.layout(
      root, in: initialContainingBlock, at: .origin, floats: &floats)
    var fragment = laidOut.fragment
    // The root element's margins do not collapse with anything
    // (CSS 2, section 8.3.1), so its top margin is all there is above it.
    fragment.borderBox.origin.y = fragment.margin.top
    fragment.borderBox.origin.x += laidOut.relativeOffset.x
    fragment.borderBox.origin.y += laidOut.relativeOffset.y
    let positioning = AbsolutePositioning(
      tree: tree,
      boxes: Self.absolutelyPositionedBoxes(in: root),
      viewport: viewport,
      layout: AbsoluteBoxLayout(blockLayout: blockLayout)
    )
    return FragmentTree(viewport: viewport, root: positioning.placingBoxes(in: fragment))
  }

  /// Every absolutely positioned box in the box tree under `box`, by node.
  private static func absolutelyPositionedBoxes(in box: Box) -> [StyledNodeID: Box] {
    var found: [StyledNodeID: Box] = [:]
    for child in box.children {
      found.merge(absolutelyPositionedBoxes(in: child)) { first, _ in first }
      if child.isAbsolutelyPositioned, let node = child.node {
        found[node] = child
      }
    }
    return found
  }
}
