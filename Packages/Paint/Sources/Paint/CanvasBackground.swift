import DisplayList
import Layout
import StyleOutput

/// The canvas background and which elements gave theirs to it.
///
/// [CSS Backgrounds 3, section 2.11.1](https://drafts.csswg.org/css-backgrounds-3/#root-background):
/// "The background of the root element becomes the canvas background and
/// its background painting area extends to cover the entire canvas. [...]
/// the root element does not paint this background again, i.e. the used
/// value of its background is transparent."
///
/// [Section 2.11.2](https://drafts.csswg.org/css-backgrounds-3/#body-background):
/// "if the computed value of background-image on the root element is none
/// and its background-color is transparent, user agents must instead
/// propagate the computed values of the background properties from that
/// element's first HTML BODY or XHTML body child element. The used values
/// of that BODY element's background properties are their initial values".
///
/// The styled tree does not say which element is `body` (see `AGENT.md`):
/// the body is taken to be the root's first child element that has a box.
/// That is right for every document the HTML parser builds, where the root's
/// element children are `head` (not displayed) and `body`.
struct CanvasBackground {
  /// The canvas color, or nil when no element gives one.
  var color: Color?

  /// The elements whose background is the canvas's and is not painted on
  /// their own box: always the root, and the body when its background was
  /// propagated.
  var propagatedFrom: Set<StyledNodeID> = []

  /// The element whose background images are the canvas's, and its box:
  /// their positioning area is that element's, and they paint over the
  /// whole canvas (section 2.11.1).
  var imageSource: (node: StyledNodeID, placed: PlacedBox)?

  /// The bottom-right corner of the root's border box.
  private var documentExtent = Point(x: 0, y: 0)

  init(styledTree: StyledTree, root: BoxFragment?) {
    guard let root, let rootNode = root.node else { return }
    documentExtent = Point(
      x: root.borderBox.origin.x + root.borderBox.size.width,
      y: root.borderBox.origin.y + root.borderBox.size.height
    )
    propagatedFrom = [rootNode]
    let rootPlaced = PlacedBox(box: root, parentOrigin: .zero)
    if Self.hasBackground(rootNode, in: styledTree) {
      take(rootNode, placed: rootPlaced, in: styledTree)
      return
    }
    guard let body = Self.body(of: root, rootNode: rootNode, in: styledTree) else { return }
    propagatedFrom.insert(body.node)
    take(
      body.node, placed: PlacedBox(box: body.box, parentOrigin: rootPlaced.origin), in: styledTree)
  }

  /// Makes `node`'s background the canvas's.
  private mutating func take(_ node: StyledNodeID, placed: PlacedBox, in tree: StyledTree) {
    let backgroundColor = Self.backgroundColor(of: node, in: tree)
    if backgroundColor.alpha > 0 {
      color = Color(backgroundColor)
    }
    if tree.style(of: node).backgroundImage.contains(where: { $0 != .none }) {
      imageSource = (node, placed)
    }
  }

  /// Whether an element has a background to give: a color that is not
  /// transparent, or an image ("the computed value of background-image on
  /// the root element is none and its background-color is transparent").
  private static func hasBackground(_ node: StyledNodeID, in tree: StyledTree) -> Bool {
    backgroundColor(of: node, in: tree).alpha > 0
      || tree.style(of: node).backgroundImage.contains { $0 != .none }
  }

  /// The part of the canvas a display list fills: the viewport, and more
  /// where the document is bigger.
  func area(viewport: Size) -> Rectangle {
    Rectangle(
      left: 0,
      top: 0,
      width: max(viewport.width, documentExtent.x),
      height: max(viewport.height, documentExtent.y)
    )
  }

  private static func backgroundColor(of node: StyledNodeID, in tree: StyledTree) -> AbsoluteColor {
    let style = tree.style(of: node)
    return style.backgroundColor.resolved(currentColor: style.color)
  }

  /// The first box child of the root fragment that an element child of the
  /// root element generated.
  private static func body(
    of root: BoxFragment,
    rootNode: StyledNodeID,
    in tree: StyledTree
  ) -> (node: StyledNodeID, box: BoxFragment)? {
    for child in root.children {
      guard case .box(let box) = child, let node = box.node else { continue }
      if tree.parent(of: node) == rootNode, tree.kind(of: node) == .element {
        return (node, box)
      }
    }
    return nil
  }
}
