import StyleOutput

extension InlineContent {
  /// The `text-justify` that says whether there is an opportunity between
  /// two spans: that of "their nearest common ancestor"
  /// ([CSS Text 3, section 6.4.1](https://drafts.csswg.org/css-text-3/#justify-algos)),
  /// which for one span is its parent.
  func textJustify(between first: Int, and second: Int, in container: ComputedStyle)
    -> TextJustify
  {
    var box = box(holdingSpan: first)
    while let index = box, !paragraph.inlineBoxes[index].spans.contains(second) {
      box = parent(of: index)
    }
    return box.map { boxes[$0].style.textJustify } ?? container.textJustify
  }
}
