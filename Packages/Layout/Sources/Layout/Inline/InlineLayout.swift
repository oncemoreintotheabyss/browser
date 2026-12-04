import DisplayList
import StyleOutput

/// Where the content box of a block container that holds lines is.
struct LineFrame: Sendable {
  /// The top-left corner of the content box in the container's border box.
  var origin: Point

  /// The same corner in the block formatting context.
  var position: Point

  /// The width of the content box.
  var width: Double

  /// The container's border box in the block formatting context.
  var containerOrigin: Point {
    Point(x: position.x - origin.x, y: position.y - origin.y)
  }
}

/// Lays out an inline formatting context: the inline-level children of one
/// block container, in line boxes stacked from the top of its content box.
///
/// [CSS 2, section 9.4.2](https://drafts.csswg.org/css2/#inline-formatting):
/// "When several inline-level boxes cannot fit horizontally within a single
/// line box, they are distributed among two or more vertically-stacked line
/// boxes. Thus, a paragraph is a vertical stack of line boxes. Line boxes
/// are stacked with no vertical separation (except as specified elsewhere)
/// and they never overlap."
///
/// [Section 9.5](https://drafts.csswg.org/css2/#floats): "a line box next
/// to a float is shortened to make room for the margin box of the float.
/// [...] If a shortened line box is too small to contain any content, then
/// the line box is shifted downward (and its width recomputed) until either
/// some content fits or there are no more floats present." A line is too
/// small when what is on it overflows it, which only happens when it holds
/// a single piece that cannot be broken.
struct InlineLayout {
  let measurer: StyledTextMeasurer

  /// The line boxes and the floats among them, and the distance from the
  /// top of the content box to the bottom of the last line.
  struct Result {
    var fragments: [Fragment] = []
    var height = 0.0
    var hasLines = false
  }

  /// What carries over from one line to the next.
  private struct LinesState {
    let frame: LineFrame
    var breaker: LineBreaker
    var placement: HorizontalPlacement
    var floats: InlineFloats

    /// How far down from the top of the content box the next line goes.
    var offset = 0.0

    /// The static positions of absolutely positioned boxes on a line that
    /// does not exist, which have no line fragment to go in.
    var staticPositions: [Fragment] = []

    /// The top of the next line in the block formatting context.
    var top: Double { frame.position.y + offset }
  }

  /// Lays out `content` in line boxes in `frame`, beside and below the
  /// floats of its block formatting context, adding its own floats to them.
  func layout(
    _ content: InlineContent,
    container: ComputedStyle,
    frame: LineFrame,
    floats: inout FloatContext
  ) -> Result {
    let widths = InlineWidths(content: content, measurer: measurer)
    var state = LinesState(
      frame: frame,
      breaker: LineBreaker(widths: widths, items: content.items),
      placement: HorizontalPlacement(widths: widths),
      floats: InlineFloats(
        floats: content.floats,
        context: floats,
        left: frame.position.x,
        right: frame.position.x + frame.width,
        lineHeight: InlineMetrics(style: container, measurer: measurer).lineHeight
      )
    )
    var result = Result()
    while let line = nextLine(&state, content: content, container: container) {
      if let line {
        result.fragments.append(.line(line))
        result.hasLines = true
      }
      result.fragments.append(contentsOf: state.staticPositions)
      state.staticPositions = []
      // A float's fragment follows the line it was met on.
      for index in state.floats.takePlaced() {
        let float = content.floats[index].fragment(
          in: state.floats.context, containerOrigin: frame.containerOrigin)
        result.fragments.append(.box(float))
      }
    }
    result.height = state.offset
    floats = state.floats.context
    return result
  }

  /// Fills and builds the next line. Answers nil when there are no more
  /// lines, and a nil line for a line that does not exist.
  private func nextLine(
    _ state: inout LinesState,
    content: InlineContent,
    container: ComputedStyle
  ) -> LineFragment?? {
    let trimming = LineTrimming(measurer: measurer)
    while true {
      state.floats.startLine(at: state.top)
      let saved = state
      guard
        let line = state.breaker.nextLine(available: state.floats.band.width, floats: &state.floats)
      else {
        state.floats.finishLine(bottom: state.top)
        return nil
      }
      let (items, trailingHangingWidth) = trimming.trimmed(line)
      let placed = state.placement.place(items)
      let band = state.floats.band
      guard Self.exists(items, endsWithForcedBreak: line.endsWithForcedBreak, in: content) else {
        state.staticPositions = Self.staticPositions(
          in: items,
          at: Point(
            x: band.left - state.frame.position.x + state.frame.origin.x,
            y: state.frame.origin.y + state.offset
          )
        )
        state.floats.finishLine(bottom: state.top)
        return .some(nil)
      }
      if placed.width - trailingHangingWidth > band.width, band.isShortened,
        let below = state.floats.context.nextBottom(below: state.top)
      {
        state = saved
        state.offset = below - state.frame.position.y
        continue
      }
      // Spaces before a forced break hang only if they would overflow
      // (CSS Text 3, section 4.1.2: "conditionally hang").
      let spacesFitBeforeBreak = line.endsWithForcedBreak && placed.width <= band.width
      let fragment = LineBoxBuilder(
        content: content,
        measurer: measurer,
        container: container,
        available: band.width
      ).line(
        placed.items,
        width: placed.width,
        hangingWidth: spacesFitBeforeBreak ? 0 : trailingHangingWidth,
        origin: Point(
          x: band.left - state.frame.position.x + state.frame.origin.x,
          y: state.frame.origin.y + state.offset
        )
      )
      state.offset += fragment.rectangle.size.height
      state.floats.finishLine(bottom: state.top)
      return fragment
    }
  }

  /// The static positions of the absolutely positioned boxes among `items`,
  /// all at `origin`: the start of a line that does not exist, and so has
  /// no height and no content to come after.
  private static func staticPositions(in items: [InlineItem], at origin: Point) -> [Fragment] {
    items.compactMap { item in
      guard case .absolute(let node) = item else { return nil }
      return StaticPosition.placeholder(
        for: node,
        at: Rectangle(origin: origin, size: Size(width: 0, height: 0))
      )
    }
  }

  /// Whether a line exists at all.
  ///
  /// Section 9.4.2: "Line boxes that contain no text, no preserved white
  /// space, no inline elements with non-zero margins, padding, or borders,
  /// and no other in-flow content (such as images, inline blocks or inline
  /// tables), and do not end with a preserved newline must be treated as
  /// zero-height line boxes for the purposes of determining the positions of
  /// any elements inside of them, and must be treated as not existing for
  /// any other purpose." Such a line makes no fragment: the empty inline
  /// boxes on it have nothing to paint.
  static func exists(
    _ items: [InlineItem],
    endsWithForcedBreak: Bool,
    in content: InlineContent
  ) -> Bool {
    if endsWithForcedBreak { return true }
    return items.contains { item in
      switch item {
      case .atomic, .tab: true
      case .end(let index), .start(let index): content.boxes[index].hasNonZeroEdges
      case .absolute, .float, .forcedBreak: false
      case .text(let segment): !segment.text.isEmpty
      }
    }
  }
}
