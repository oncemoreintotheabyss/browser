import StyleOutput

/// Flattens the inline-level children of a block container into the items
/// of its inline formatting context, collapsing white space on the way.
struct InlineContentBuilder {
  let measurer: StyledTextMeasurer

  /// The block container's content box, which percentages on inline boxes'
  /// padding, margins, and offsets refer to.
  let containingBlock: ContainingBlock

  /// Lays out an atomic inline.
  let layoutAtomic: (Box) -> LaidOutBlock

  /// Lays out a float.
  let layoutFloat: (Box) -> LaidOutFloat

  private var content = InlineContent()
  private var collapsing = WhiteSpaceCollapsing()

  init(
    measurer: StyledTextMeasurer,
    containingBlock: ContainingBlock,
    layoutAtomic: @escaping (Box) -> LaidOutBlock,
    layoutFloat: @escaping (Box) -> LaidOutFloat
  ) {
    self.measurer = measurer
    self.containingBlock = containingBlock
    self.layoutAtomic = layoutAtomic
    self.layoutFloat = layoutFloat
  }

  /// The content of a block container whose children are inline-level.
  mutating func build(_ children: [Box]) -> InlineContent {
    for child in children {
      append(child)
    }
    return content
  }

  private mutating func append(_ box: Box) {
    if box.isAbsolutelyPositioned, let node = box.node {
      // Out of flow, like a float, but taking no room at all: it is laid
      // out once its containing block is (see ``AbsolutePositioning``).
      content.items.append(.absolute(node))
      return
    }
    if box.isFloat {
      // A float is out of flow: white space on either side of it collapses
      // as if it were not there.
      content.items.append(.float(content.floats.count))
      content.floats.append(layoutFloat(box))
      return
    }
    switch box.kind {
    case .text(let text):
      guard let node = box.node else { return }
      let processed = collapsing.process(text, collapse: box.style.whiteSpaceCollapse)
      let segmenter = TextSegmenter(measurer: measurer, node: node, style: box.style)
      content.items.append(contentsOf: segmenter.items(of: processed))
    case .inline:
      let index = content.boxes.count
      content.boxes.append(info(for: box))
      content.items.append(.start(index))
      for child in box.children {
        append(child)
      }
      content.items.append(.end(index))
    case .atomicInline, .block:
      // A block-level box cannot be here once the box tree is built; laying
      // it out as an atomic inline keeps its content visible if it is.
      collapsing.passContent()
      content.items.append(.atomic(content.atomics.count))
      content.atomics.append(AtomicInline(block: layoutAtomic(box), style: box.style))
    }
  }

  private func info(for box: Box) -> InlineBoxInfo {
    let width = containingBlock.width
    let margin = { (value: LengthPercentageOrAuto) in
      value.lengthPercentage?.resolved(against: width) ?? 0
    }
    return InlineBoxInfo(
      node: box.node,
      style: box.style,
      edges: BoxEdges(style: box.style, containingBlockWidth: width),
      marginLeft: margin(box.style.marginLeft),
      marginRight: margin(box.style.marginRight),
      hasStartEdge: box.hasStartEdge,
      hasEndEdge: box.hasEndEdge,
      relativeOffset: RelativeOffset.of(box.style, in: containingBlock)
    )
  }
}
