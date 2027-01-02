import DisplayList
import StyleOutput
import Typesetting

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
/// Typesetting breaks the lines and places what is on them; this decides
/// each line's width and where it goes, and builds its fragment.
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

  /// The `text-overflow` of the lines, or nil when nothing of them is hidden.
  var overflow: LineOverflow?

  /// What the last line that shows ends in when the lines are clamped, or nil
  /// outside a line-clamp container.
  var ellipsis: LineMark?

  /// The line boxes and the floats among them, and the distance from the
  /// top of the content box to the bottom of the last line.
  struct Result {
    var fragments: [Fragment] = []
    var height = 0.0
    var hasLines = false
  }

  /// What carries over from one line to the next.
  struct LinesState {
    let frame: LineFrame
    var floats: InlineFloats

    /// Where the next line starts in the paragraph's text.
    var start = 0

    /// How many lines, existing or not, are done.
    var lineCount = 0

    /// Whether the line above ended at a forced break.
    var followsForcedBreak = false

    /// The floats already met on a line.
    var metFloats: Set<Int> = []

    /// How far down from the top of the content box the next line goes.
    var offset = 0.0

    /// The static positions of absolutely positioned boxes on a line that
    /// does not exist, which have no line fragment to go in.
    var staticPositions: [Fragment] = []

    /// The ellipsis the next line ends in, or nil when it is not the last that
    /// shows.
    var ellipsis: LineMark?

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
    var lines = Lines(
      content: content,
      container: container,
      measurer: measurer,
      overflow: overflow,
      source: LineSource(content: content, measurer: measurer.measurer),
      placement: LinePlacement(content: content, measurer: measurer)
    )
    var state = LinesState(
      frame: frame,
      floats: InlineFloats(
        floats: content.floats,
        context: floats,
        left: frame.position.x,
        right: frame.position.x + frame.width,
        lineHeight: InlineMetrics(style: container, measurer: measurer).lineHeight
      )
    )
    var result = Result()
    var done = false
    let startsPastClampPoint = floats.isPastClampPoint
    while !done {
      let isSuppressed = !startsPastClampPoint && state.floats.context.isPastClampPoint
      let line = lines.next(clampedTo: ellipsis, &state)
      done = line == nil
      if var line = line ?? nil {
        if isSuppressed { line.isSuppressed = true }
        result.fragments.append(.line(line))
        result.hasLines = true
      }
      result.fragments.append(contentsOf: state.staticPositions)
      state.staticPositions = []
      // A float's fragment follows the line it was met on.
      for index in state.floats.takePlaced() {
        var float = content.floats[index].fragment(
          in: state.floats.context, containerOrigin: frame.containerOrigin)
        if isSuppressed { float.isSuppressed = true }
        result.fragments.append(.box(float))
      }
      if !isSuppressed { result.height = state.offset }
    }
    floats = state.floats.context
    return result
  }

  /// Fills and builds lines one at a time.
  struct Lines {
    let content: InlineContent
    let container: ComputedStyle
    let measurer: StyledTextMeasurer
    let overflow: LineOverflow?
    var source: LineSource
    let placement: LinePlacement

    /// The next line. Answers nil when there are no more lines, and a nil
    /// line for a line that does not exist.
    mutating func next(_ state: inout LinesState) -> LineFragment?? {
      while state.start < content.length || state.lineCount == 0 {
        state.floats.startLine(at: state.top)
        let saved = state
        guard let line = fill(&state), line.range.upperBound > state.start || state.lineCount == 0
        else { break }
        let placed = placement.place(line, absolutes: absolutes(on: line))
        let band = state.floats.band
        guard placed.exists else {
          state.staticPositions = staticPositions(on: line, state: state)
          finish(line, state: &state)
          return .some(nil)
        }
        let overflows = line.width > band.width - reserved(state)
        if overflows, band.isShortened,
          let below = state.floats.context.nextBottom(below: state.top)
        {
          // The line goes below the floats, but the floats met while
          // filling it stay where they were placed: restoring them too
          // would meet them again lower down, place them there, and never
          // find room (#544).
          let floats = state.floats
          let metFloats = state.metFloats
          state = saved
          state.floats = floats
          state.metFloats = metFloats
          state.offset = below - state.frame.position.y
          continue
        }
        if overflows, state.ellipsis != nil { return ellipsisAlone(&state) }
        let fragment = build(placed, line: line, state: state)
        state.offset += fragment.rectangle.size.height
        finish(line, state: &state)
        return fragment
      }
      placeLeftovers(&state)
      return nil
    }

    /// The next line's indentation.
    func indent(_ state: LinesState) -> Double {
      container.textIndent.indentation(
        isFirstLine: state.lineCount == 0, followsForcedBreak: state.followsForcedBreak,
        in: state.frame.width)
    }

    /// The line from `state.start`, at the width the floats leave, which
    /// narrows as floats met on it are placed beside it.
    private mutating func fill(_ state: inout LinesState) -> TextLine? {
      let indent = indent(state)
      let reserved = reserved(state)
      var width = state.floats.band.width - reserved
      while let line = source.line(from: state.start, width: width) {
        guard let (index, offset) = firstUnmetFloat(on: line, met: state.metFloats) else {
          return line
        }
        state.metFloats.insert(index)
        let used = LinePosition(line: line).left(of: offsetBeforeSpaces(offset))
        let usedWidth = used == 0 ? 0 : used + indent
        if let narrower = state.floats.floatMet(index, usedWidth: usedWidth) {
          width = narrower - reserved
        }
      }
      return nil
    }

    /// The first float on `line` not met yet, and where it is. A float at
    /// the line's end is met on it, as it is met before what follows.
    private func firstUnmetFloat(on line: TextLine, met: Set<Int>) -> (Int, Int)? {
      for marker in content.markers {
        guard case .float(let index) = marker.kind, !met.contains(index) else { continue }
        let end = line.range.upperBound
        let isOnLine =
          line.range.lowerBound <= marker.offset
          && (marker.offset < end || (marker.offset == end && !line.endsWithForcedBreak))
        if isOnLine { return (index, marker.offset) }
      }
      return nil
    }

    /// `offset` moved back over the spaces before it, which would be
    /// removed or hang if the line ended there, so they take no room
    /// beside a float.
    private func offsetBeforeSpaces(_ offset: Int) -> Int {
      let text = placement.leaves.text
      var offset = offset
      while offset > 0, text[offset - 1] == 0x20 {
        offset -= 1
      }
      return offset
    }

    /// The absolutely positioned boxes whose static position is on `line`:
    /// those before a character on it, or at the end of the text on the
    /// last line.
    private func absolutes(on line: TextLine) -> [OutOfFlowMarker] {
      content.markers.filter { marker in
        guard case .absolute = marker.kind else { return false }
        return line.range.contains(marker.offset)
          || (marker.offset == content.length && line.range.upperBound == content.length)
      }
    }

    /// Placeholders for the static positions on a line that does not
    /// exist: at its start, since it has no height and nothing to come
    /// before them.
    private func staticPositions(on line: TextLine, state: LinesState) -> [Fragment] {
      let origin = lineOrigin(state)
      return absolutes(on: line).compactMap { marker in
        guard case .absolute(let node) = marker.kind else { return nil }
        return StaticPosition.placeholder(
          for: node, at: Rectangle(origin: origin, size: Size(width: 0, height: 0)))
      }
    }

    /// Where the line box goes in the block container's border box.
    func lineOrigin(_ state: LinesState) -> Point {
      Point(
        x: state.floats.band.left - state.frame.position.x + state.frame.origin.x,
        y: state.frame.origin.y + state.offset
      )
    }

    private func build(_ placed: PlacedLine, line: TextLine, state: LinesState) -> LineFragment {
      let band = state.floats.band
      let justified = justified(line, state: state)
      let placed =
        justified.map { placement.place($0.line, absolutes: absolutes(on: line)) } ?? placed
      // Spaces before a forced break hang only if they would overflow
      // (CSS Text 3, section 4.1.2: "conditionally hang").
      // Before an ellipsis they always go: those "that would hang
      // (conditionally or not) had the ellipsis not been inserted get removed"
      // (CSS Overflow 4, section 4.2).
      let spacesFit =
        state.ellipsis == nil && line.endsWithForcedBreak
        && placed.width <= band.width - indent(state)
      var builder = builder(state, alignment: alignment(of: line))
      builder.spaceJustification = justified?.added
      return builder.line(
        placed.items,
        width: placed.width,
        hangingWidth: spacesFit ? 0 : placed.hangingWidth,
        origin: lineOrigin(state)
      )
    }

    /// `text-align`, or for the last line and one before a forced break
    /// `text-align-last`.
    private func alignment(of line: TextLine) -> TextAlign {
      guard line.endsWithForcedBreak || line.range.upperBound >= content.length else {
        return container.textAlign
      }
      return container.textAlignLast.resolved(textAlign: container.textAlign)
    }

    func builder(_ state: LinesState, alignment: TextAlign) -> LineBoxBuilder {
      LineBoxBuilder(
        content: content,
        measurer: measurer,
        container: container,
        alignment: alignment,
        available: state.floats.band.width,
        indent: indent(state),
        overflow: overflow,
        ellipsis: state.ellipsis
      )
    }

    /// The line widened to fill the line box, when it is to be justified.
    private func justified(_ line: TextLine, state: LinesState)
      -> (line: TextLine, added: Double)?
    {
      guard alignment(of: line) == .justify else { return nil }
      let justification = Justification(
        text: placement.leaves.text,
        textJustify: { content.textJustify(between: $0, and: $1, in: container) }
      )
      return justification.justified(line, to: state.floats.band.width - reserved(state))
    }

    private func finish(_ line: TextLine, state: inout LinesState) {
      state.start = line.range.upperBound
      state.lineCount += 1
      state.followsForcedBreak = line.endsWithForcedBreak
      state.floats.finishLine(bottom: state.top)
      let clear = content.clear(afterBreakOf: line).physical(in: container.direction)
      if let floatsBottom = state.floats.context.clearance(clear) {
        state.offset = max(state.offset, floatsBottom - state.frame.position.y)
      }
    }

    /// Floats and static positions that no line held, because there was no
    /// text left: at the top of the next line.
    private func placeLeftovers(_ state: inout LinesState) {
      state.floats.startLine(at: state.top)
      for marker in content.markers {
        guard case .float(let index) = marker.kind, !state.metFloats.contains(index) else {
          continue
        }
        state.metFloats.insert(index)
        _ = state.floats.floatMet(index, usedWidth: 0)
      }
      state.floats.finishLine(bottom: state.top)
      guard state.lineCount == 0 else { return }
      let origin = lineOrigin(state)
      state.staticPositions = content.markers.compactMap { marker in
        guard case .absolute(let node) = marker.kind else { return nil }
        return StaticPosition.placeholder(
          for: node, at: Rectangle(origin: origin, size: Size(width: 0, height: 0)))
      }
    }
  }
}
