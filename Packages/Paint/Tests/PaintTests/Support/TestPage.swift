import DisplayList
import Layout
import Paint
import StyleOutput

/// A small document built in a test: a styled tree with a root element, and
/// the fragments a test lays out for it by hand.
struct TestPage {
  var tree: StyledTree
  var viewport = Size(width: 100, height: 50)

  /// A page whose root element has `rootStyle`. By default the root has a
  /// white background, so that no child's background goes to the canvas.
  init(rootStyle: ComputedStyle = style { $0.backgroundColor = .absolute(AbsoluteColor(.white)) }) {
    tree = StyledTree()
    tree.setRoot(style: rootStyle, origin: StyledNodeOrigin(node: 0))
  }

  /// The root element.
  var root: StyledNodeID { StyledNodeID(index: 0) }

  /// Adds an element under `parent` (the root when nil).
  mutating func element(
    _ style: ComputedStyle = ComputedStyle(),
    in parent: StyledNodeID? = nil
  ) -> StyledNodeID {
    tree.appendElement(
      style: style,
      origin: StyledNodeOrigin(node: UInt64(tree.count)),
      to: parent ?? root
    )
  }

  /// Adds a text node under `parent`.
  mutating func text(_ text: String, in parent: StyledNodeID) -> StyledNodeID {
    tree.appendText(text, origin: StyledNodeOrigin(node: UInt64(tree.count)), to: parent)
  }

  /// The display list for a fragment tree whose root is `root`.
  func paint(
    _ root: BoxFragment?,
    scale: Double = 1,
    selection: TextSelectionHighlight? = nil
  ) -> [Command] {
    let painter = DocumentPainter(
      styledTree: tree,
      textShaper: FakeGlyphRunShaper(),
      scale: scale,
      selection: selection
    )
    return painter.displayList(for: FragmentTree(viewport: viewport, root: root)).commands
  }
}

/// A computed style changed by `configure`.
func style(_ configure: (inout ComputedStyle) -> Void) -> ComputedStyle {
  var style = ComputedStyle()
  configure(&style)
  return style
}

/// A block fragment.
func block(
  _ node: StyledNodeID?,
  _ left: Double,
  _ top: Double,
  _ width: Double,
  _ height: Double,
  border: EdgeSizes = .zero,
  children: [Fragment] = []
) -> BoxFragment {
  BoxFragment(
    kind: .block,
    node: node,
    borderBox: Rectangle(left: left, top: top, width: width, height: height),
    border: border,
    children: children
  )
}

/// A fill of a rectangle.
func fill(_ left: Double, _ top: Double, _ width: Double, _ height: Double, _ color: Color)
  -> Command
{
  .fillRectangle(
    rectangle: Rectangle(left: left, top: top, width: width, height: height), color: color)
}

/// The white fill of a 100 by 50 canvas that starts every test page's list.
let whiteCanvas = fill(0, 0, 100, 50, .white)

let red = Color(red: 1, green: 0, blue: 0)
let green = Color(red: 0, green: 0.5, blue: 0)
let blue = Color(red: 0, green: 0, blue: 1)

extension AbsoluteColor {
  /// The computed-style form of a display list color.
  init(_ color: Color) {
    self.init(red: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
  }
}
