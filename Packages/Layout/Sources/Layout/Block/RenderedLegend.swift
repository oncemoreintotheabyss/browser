import DisplayList
import StyleOutput

/// A fieldset's rendered legend, laid out over the fieldset's top border,
/// and the room it takes there.
///
/// [HTML, section 15.3.13](https://html.spec.whatwg.org/multipage/rendering.html#the-fieldset-and-legend-elements):
/// "The element is expected to be positioned in the inline direction as is
/// normal for blocks (e.g., taking into account margins and the
/// 'justify-self' property), and in the block direction such that its
/// border box is centered over the border on the block-start side of the
/// fieldset element. For the purpose of this positioning, the legend's
/// inline-size is constrained by the fieldset's inline content size as if
/// it had used its computed inline padding." "If the computed value of
/// 'inline-size' is 'auto', then the used value is the fit-content inline
/// size." And of the fieldset: "The space allocated for the element's
/// border on the block-start side is expected to be the element's
/// 'border-block-start-width' or the rendered legend's margin box size in
/// the fieldset's block-flow direction, whichever is greater."
struct RenderedLegend {
  /// The legend's fragment, relative to the fieldset's border box.
  var fragment: BoxFragment

  /// The room at the top of the fieldset for its top border and the
  /// legend: where its padding starts.
  var blockStartSpace: Double

  /// How far the legend spills past the fieldset's top border.
  var spill: Double

  /// Lays out `legend` over the top border of a fieldset whose edges are
  /// `edges` and whose content box is `containingBlock`'s width.
  init(
    laying legend: Box,
    fieldsetEdges edges: BoxEdges,
    in containingBlock: ContainingBlock,
    blockLayout: BlockLayout
  ) {
    let legendEdges = BoxEdges(style: legend.style, containingBlockWidth: containingBlock.width)
    let rules = BlockWidth(
      box: legend, edges: legendEdges, containingBlock: containingBlock,
      measurer: blockLayout.measurer, needsContents: true)
    let available = rules.fitContentAvailable
    let width = rules.limited(
      rules.preferred(legend.style.width, available: available) ?? rules.fitContent(available))
    var floats = FloatContext()
    let laidOut = blockLayout.layout(
      legend, in: containingBlock, at: .origin, floats: &floats, width: rules.solved(width: width))
    var fragment = laidOut.fragment
    let height = fragment.borderBox.size.height
    let border = edges.border.top
    // Centered over the border when the border is the taller, and never
    // over the legend's own top margin.
    var top = fragment.margin.top
    if height < border {
      top = max(top, (border - height) / 2)
    }
    fragment.borderBox.origin.x += edges.border.left + edges.padding.left + laidOut.relativeOffset.x
    fragment.borderBox.origin.y = top + laidOut.relativeOffset.y
    self.fragment = fragment
    blockStartSpace = max(border, top + height + fragment.margin.bottom)
    spill = blockStartSpace - border
  }

  /// The fieldset's edges as its anonymous content box sees them: the top
  /// border is the room the legend leaves.
  func contentEdges(of edges: BoxEdges) -> BoxEdges {
    var result = edges
    result.border.top = blockStartSpace
    return result
  }
}
