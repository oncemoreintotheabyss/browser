import StyleOutput

/// Something on a line with its vertical alignment worked out. Distances are
/// down from a baseline, so negative is above it.
struct AlignedItem: Sendable {
  enum LineRelative: Sendable {
    case top
    case bottom
  }

  var item: PlacedItem

  /// Where the item's baseline is, below its parent's baseline. Not used for
  /// an item aligned to the line box.
  var shift: Double

  /// Set for `vertical-align: top` and `bottom`.
  var lineRelative: LineRelative?

  /// The top and bottom of the item's aligned subtree, relative to its own
  /// baseline: the item and the aligned subtrees of its children that are
  /// not aligned to the line box.
  var subtreeTop: Double
  var subtreeBottom: Double

  var children: [AlignedItem] = []
}

/// Aligns the items of a line vertically and works out the height of the
/// line box.
///
/// [CSS 2, section 10.8](https://drafts.csswg.org/css2/#line-height): "The
/// height of a line box is determined as follows:
///
/// 1. The height of each inline-level box in the line box is calculated. For
///    replaced elements, inline-block elements, and inline-table elements,
///    this is the height of their margin box; for inline boxes, this is
///    their line-height.
/// 2. The inline-level boxes are aligned vertically according to their
///    vertical-align property. In case they are aligned top or bottom, they
///    must be aligned so as to minimize the line box height.
/// 3. The line box height is the distance between the uppermost box top and
///    the lowermost box bottom. (This includes the strut [...].)"
///
/// Every inline box counts with its own font's A' and D', whether or not it
/// holds text, and so does every run of text with its own: the "strut" of
/// section 10.8.1 for an inline box without glyphs is applied to every
/// inline box, which is what browsers do and what CSS Inline 3 specifies.
struct VerticalAlignment {
  let content: InlineContent
  let measurer: StyledTextMeasurer

  /// Aligns items whose parent has the given metrics.
  func align(_ items: [PlacedItem], in parent: InlineMetrics) -> [AlignedItem] {
    items.map { align($0, in: parent) }
  }

  private func align(_ item: PlacedItem, in parent: InlineMetrics) -> AlignedItem {
    switch item {
    case .text(let text):
      // Text sits on its parent's baseline: `vertical-align` moves boxes.
      let metrics = InlineMetrics(style: text.style, measurer: measurer)
      return AlignedItem(
        item: item,
        shift: 0,
        subtreeTop: -metrics.ascentWithLeading,
        subtreeBottom: metrics.descentWithLeading
      )
    case .inline(let piece):
      let style = content.boxes[piece.boxIndex].style
      let metrics = InlineMetrics(style: style, measurer: measurer)
      let children = align(piece.children, in: metrics)
      var aligned = aligned(
        item,
        style: style,
        above: metrics.ascentWithLeading,
        below: metrics.descentWithLeading,
        in: parent
      )
      for child in children where child.lineRelative == nil {
        aligned.subtreeTop = min(aligned.subtreeTop, child.shift + child.subtreeTop)
        aligned.subtreeBottom = max(aligned.subtreeBottom, child.shift + child.subtreeBottom)
      }
      aligned.children = children
      return aligned
    case .absolute:
      // Takes no room, so it makes nothing taller.
      return AlignedItem(item: item, shift: 0, subtreeTop: 0, subtreeBottom: 0)
    case .atomic(let index, _):
      let atomic = content.atomics[index]
      let above = AtomicBaseline(block: atomic.block, style: atomic.style).ascent
      let height = atomic.block.fragment.borderBox.size.height
      let marginBoxHeight = atomic.block.fragment.margin.vertical + height
      return aligned(
        item, style: atomic.style, above: above, below: marginBoxHeight - above, in: parent)
    }
  }

  /// An inline-level box aligned by its `vertical-align`, with an alignment
  /// box reaching `above` over its baseline and `below` under it.
  ///
  /// [Section 10.8.1](https://drafts.csswg.org/css2/#propdef-vertical-align):
  /// "The following values only have meaning with respect to a parent inline
  /// element, or to the strut of a parent block container element."
  private func aligned(
    _ item: PlacedItem,
    style: ComputedStyle,
    above: Double,
    below: Double,
    in parent: InlineMetrics
  ) -> AlignedItem {
    var aligned = AlignedItem(item: item, shift: 0, subtreeTop: -above, subtreeBottom: below)
    // `baseline-shift` moves the box from where `alignment-baseline` puts it.
    let alignment = Self.alignmentShift(
      style.alignmentBaseline, above: above, below: below, in: parent)
    switch style.baselineShift {
    case .bottom:
      aligned.lineRelative = .bottom
    case .top:
      aligned.lineRelative = .top
    case .center:
      // Taken as `middle`, as browsers lay it out.
      aligned.shift = Self.middle(above: above, below: below, in: parent)
    case .length(let length):
      // "Raise (positive value) or lower (negative value) the box by this
      // distance"; a percentage is of the element's own `line-height`.
      let lineHeight = InlineMetrics(style: style, measurer: measurer).lineHeight
      aligned.shift = alignment - length.resolved(against: lineHeight)
    case .sub:
      // "Lower the baseline of the box to the proper position for subscripts
      // of the parent's box." The position is WebKit's: a fifth of the
      // parent's font size, plus one pixel.
      aligned.shift = alignment + parent.fontSize / 5 + 1
    case .super:
      // "Raise the baseline of the box to the proper position for
      // superscripts of the parent's box." WebKit's: a third of the
      // parent's font size, plus one pixel.
      aligned.shift = alignment - (parent.fontSize / 3 + 1)
    }
    return aligned
  }

  /// Where `alignment-baseline` puts the box's baseline, below its
  /// parent's. The baselines this layout has no font metrics for take the
  /// CSS 2 value nearest them: `alphabetic`, `hanging`, and `mathematical`
  /// are `baseline`, `central` is `middle`, and `ideographic` is
  /// `text-bottom`.
  private static func alignmentShift(
    _ alignment: AlignmentBaseline, above: Double, below: Double, in parent: InlineMetrics
  ) -> Double {
    switch alignment {
    case .alphabetic, .baseline, .hanging, .mathematical:
      // "Align the baseline of the box with the baseline of the parent box."
      0
    case .central, .middle:
      middle(above: above, below: below, in: parent)
    case .ideographic, .textBottom:
      // "Align the bottom of the box with the bottom of the parent's content
      // area."
      parent.extents.descent - below
    case .textTop:
      // "Align the top of the box with the top of the parent's content area."
      -parent.extents.ascent + above
    }
  }

  /// "Align the vertical midpoint of the box with the baseline of the
  /// parent box plus half the x-height of the parent."
  private static func middle(above: Double, below: Double, in parent: InlineMetrics) -> Double {
    -parent.extents.xHeight / 2 + (above - below) / 2
  }
}
