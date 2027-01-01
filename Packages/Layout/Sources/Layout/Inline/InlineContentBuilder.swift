import StyleOutput
import Typesetting

/// Flattens the inline-level children of a block container into the
/// paragraph of its inline formatting context, collapsing white space on
/// the way: each text node is a span, each inline box a range of spans with
/// its edges, each atomic inline a span of its own.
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
  private var transforming = TextTransforming()

  /// The inline boxes open where the next span goes, outermost first.
  private var openBoxes: [Int] = []

  /// Whether nothing but collapsible spaces has come yet, which phase II
  /// removes from the start of the first line (CSS Text 3, section 4.1.2:
  /// "A sequence of collapsible spaces at the beginning of a line is
  /// removed"). Later lines start after a break opportunity, which is
  /// never before a space, or after a preserved line feed, which phase I
  /// already took the spaces from.
  private var atStart = true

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

  /// The content of a block container whose children are inline-level,
  /// whose own style is `container`.
  mutating func build(_ children: [Box], container: ComputedStyle) -> InlineContent {
    content.paragraph.style = ParagraphStyle(
      direction: container.direction == .rightToLeft ? .rightToLeft : .leftToRight,
      whiteSpace: WhiteSpace.typesetting(container),
      wordBreak: WhiteSpace.wordBreak(container),
      overflowWrap: WhiteSpace.overflowWrap(container),
      lineBreak: TextSpacing.lineBreak(container)
    )
    for child in children {
      append(child)
    }
    return content
  }

  private mutating func append(_ box: Box) {
    if box.isAbsolutelyPositioned, let node = box.node {
      // Out of flow, like a float, but taking no room at all: it is laid
      // out once its containing block is (see ``AbsolutePositioning``).
      mark(.absolute(node))
      return
    }
    if box.isFloat {
      // A float is out of flow: white space on either side of it collapses
      // as if it were not there.
      mark(.float(content.floats.count))
      content.floats.append(layoutFloat(box))
      return
    }
    switch box.kind {
    case .text(let text):
      guard let node = box.node else { return }
      appendText(text, node: node, style: box.style)
    case .inline:
      appendInlineBox(box)
    case .atomicInline, .block:
      // A block-level box cannot be here once the box tree is built; laying
      // it out as an atomic inline keeps its content visible if it is.
      appendAtomic(box)
    }
  }

  private mutating func mark(_ kind: OutOfFlowMarker.Kind) {
    content.markers.append(
      OutOfFlowMarker(kind: kind, offset: content.length, box: openBoxes.last))
  }

  private mutating func appendText(_ text: String, node: StyledNodeID, style: ComputedStyle) {
    var processed = collapsing.process(text, collapse: style.whiteSpaceCollapse)
    if atStart, WhiteSpace.collapsesSpaces(style.whiteSpaceCollapse) {
      processed.dropLeadingSpaces()
    }
    guard !processed.isEmpty else { return }
    atStart = false
    processed = transforming.apply(style.textTransform, to: processed)
    appendSpan(
      TextSpacing.span(processed.text, style: style),
      source: .text(node: node, style: style),
      sourceOffsets: processed.boundaries
    )
  }

  private mutating func appendAtomic(_ box: Box) {
    collapsing.passContent()
    transforming.passContent()
    atStart = false
    let atomic = AtomicInline(block: layoutAtomic(box), style: box.style)
    let ascent = AtomicBaseline(block: atomic.block, style: atomic.style).ascent
    let height = atomic.block.fragment.margin.vertical + atomic.block.fragment.borderBox.size.height
    appendSpan(
      TextSpan(
        atomicInline: Typesetting.AtomicInline(
          width: atomic.outerWidth, ascent: ascent, descent: height - ascent),
        font: StyledTextMeasurer.fontRequest(for: box.style)
      ),
      source: .atomic(content.atomics.count)
    )
    content.atomics.append(atomic)
  }

  private mutating func appendInlineBox(_ box: Box) {
    let index = content.boxes.count
    let info = info(for: box)
    content.boxes.append(info)
    content.paragraph.inlineBoxes.append(info.typesetting(spans: 0..<0))
    let firstSpan = content.paragraph.spans.count
    openBoxes.append(index)
    for child in box.children {
      append(child)
    }
    openBoxes.removeLast()
    if content.paragraph.spans.count == firstSpan {
      // An empty box holds one span of empty text, which gives it a place.
      appendSpan(
        TextSpan(text: "", font: StyledTextMeasurer.fontRequest(for: box.style)), source: .empty)
    }
    content.paragraph.inlineBoxes[index].spans = firstSpan..<content.paragraph.spans.count
  }

  private mutating func appendSpan(
    _ span: TextSpan, source: SpanSource, sourceOffsets: [Int] = []
  ) {
    content.paragraph.spans.append(span)
    content.sources.append(source)
    content.sourceOffsets.append(sourceOffsets)
    content.spanStarts.append(content.length)
    content.length += span.atomicInline == nil ? span.text.utf16.count : 1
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
