/// Cutting the lines of a line-clamp container.
extension InlineLayout.Lines {
  /// The next line, as ``next(_:)`` has it, counted for the line-clamp
  /// container it is in. The last that shows is laid out again to end in
  /// `ellipsis`, when something comes after it: "if the line-clamp container
  /// has exactly N lines, and there are no boxes after the Nth line, then
  /// there are no clamp opportunities after it"
  /// ([CSS Overflow 4, section 5.2](https://drafts.csswg.org/css-overflow-4/#max-lines)).
  mutating func next(
    clampedTo ellipsis: LineMark?, _ state: inout InlineLayout.LinesState
  ) -> LineFragment?? {
    let saved = state
    let line = next(&state)
    guard var clamp = state.floats.context.lineClamp, !clamp.isPassed, line ?? nil != nil
    else { return line }
    clamp.count += 1
    state.floats.context.lineClamp = clamp
    guard clamp.count == clamp.limit, clamp.isFollowed || hasLine(after: state)
    else { return line }
    state = saved
    state.ellipsis = ellipsis
    let lastLine = next(&state)
    state.ellipsis = nil
    clamp.isPassed = true
    state.floats.context.lineClamp = clamp
    return lastLine
  }

  /// Whether there is a line box after those `state` is done with.
  private mutating func hasLine(after state: InlineLayout.LinesState) -> Bool {
    var state = state
    while let line = next(&state) {
      if line != nil { return true }
    }
    return false
  }

  /// How much of the next line's width its content does not get: its
  /// indentation, and its ellipsis.
  func reserved(_ state: InlineLayout.LinesState) -> Double {
    indent(state) + (state.ellipsis?.width ?? 0)
  }

  /// A line with nothing but its ellipsis, when its content does not fit
  /// beside it: that is all pushed past the clamp point, "displacing content
  /// from the end of the line as if wrapping, until the last soft wrap
  /// opportunity" there is room before.
  func ellipsisAlone(_ state: inout InlineLayout.LinesState) -> LineFragment {
    let fragment = builder(state, alignment: container.textAlign).line(
      [], width: 0, hangingWidth: 0, origin: lineOrigin(state))
    state.offset += fragment.rectangle.size.height
    state.lineCount += 1
    state.floats.finishLine(bottom: state.top)
    return fragment
  }
}
