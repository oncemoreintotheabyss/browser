import DisplayList
import Layout
import StyleOutput

/// Every line box of a laid-out page that holds selectable text, in tree
/// order, with its text fragments at absolute positions: what hit testing
/// to a text position, selecting a paragraph, and copying read.
struct TextLayoutIndex: Sendable {
  /// A text fragment and where its rectangle's top-left corner is on the
  /// page.
  struct PlacedText: Sendable {
    let fragment: TextFragment
    let origin: Point

    var left: Double { origin.x }
    var right: Double { origin.x + fragment.rectangle.size.width }
  }

  /// A line box, absolute, with the text on it, left to right.
  struct Line: Sendable {
    let rectangle: Rectangle

    /// Which block container the line is in: equal for the lines of one
    /// block container, and different for any two.
    let block: Int

    let texts: [PlacedText]
  }

  private(set) var lines: [Line] = []
  private var blockCount = 0

  /// The index of `tree`, keeping only text whose node `isSelectable`
  /// accepts (text a page shows from its DOM, not generated content).
  init(fragmentTree tree: FragmentTree, isSelectable: (StyledNodeID) -> Bool) {
    guard let root = tree.root else { return }
    add(.box(root), parentOrigin: .zero, block: nil, isSelectable: isSelectable)
  }

  private mutating func add(
    _ fragment: Fragment,
    parentOrigin: Point,
    block: Int?,
    isSelectable: (StyledNodeID) -> Bool
  ) {
    let origin = parentOrigin.offset(by: fragment.rectangle.origin)
    switch fragment {
    case .line(let line):
      let texts = Self.texts(in: line.children, parentOrigin: origin).filter {
        isSelectable($0.fragment.node)
      }
      if !texts.isEmpty, let block {
        lines.append(
          Line(
            rectangle: Rectangle(origin: origin, size: line.rectangle.size), block: block,
            texts: texts))
      }
      // Inline-blocks on the line hold lines of their own.
      for child in line.children {
        addBoxes(in: child, parentOrigin: origin, isSelectable: isSelectable)
      }
    case .box:
      blockCount += 1
      let own = blockCount
      for child in fragment.children {
        add(child, parentOrigin: origin, block: own, isSelectable: isSelectable)
      }
    case .text:
      break
    }
  }

  /// Block-level boxes inside the inline content of a line: inline-blocks,
  /// found through the inline boxes around them.
  private mutating func addBoxes(
    in fragment: Fragment,
    parentOrigin: Point,
    isSelectable: (StyledNodeID) -> Bool
  ) {
    guard case .box(let box) = fragment else { return }
    if box.kind == .inline {
      let origin = parentOrigin.offset(by: box.borderBox.origin)
      for child in box.children {
        addBoxes(in: child, parentOrigin: origin, isSelectable: isSelectable)
      }
      return
    }
    add(fragment, parentOrigin: parentOrigin, block: nil, isSelectable: isSelectable)
  }

  private static func texts(in fragments: [Fragment], parentOrigin: Point) -> [PlacedText] {
    fragments.flatMap { fragment -> [PlacedText] in
      switch fragment {
      case .text(let text):
        return [PlacedText(fragment: text, origin: parentOrigin.offset(by: text.rectangle.origin))]
      case .box(let box) where box.kind == .inline:
        return texts(in: box.children, parentOrigin: parentOrigin.offset(by: box.borderBox.origin))
      case .box, .line:
        return []
      }
    }
  }
}
