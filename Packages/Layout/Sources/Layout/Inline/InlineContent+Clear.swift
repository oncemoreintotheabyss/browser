import StyleOutput
import Typesetting

extension InlineContent {
  /// The `clear` of the line break that ends `line`, for the line after it:
  /// `none` for a line that ends another way.
  ///
  /// `clear` applies to block-level boxes, but HTML gives it to `br`, whose
  /// break is the line feed of a generated box that inherits it
  /// ([HTML, section 15.3.4](https://html.spec.whatwg.org/multipage/rendering.html#phrasing-content-3)).
  func clear(afterBreakOf line: TextLine) -> Clear {
    guard line.endsWithForcedBreak, let span = span(at: line.range.upperBound - 1),
      let box = box(holdingSpan: span)
    else { return .none }
    return boxes[box].style.clear
  }
}
