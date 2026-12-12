import StyleOutput

/// Which axes size containment makes a box ignore its contents on.
///
/// [CSS Containment 2, section 3.2](https://drafts.csswg.org/css-contain-2/#containment-size):
/// "The size of a size containment box is determined as if the element
/// had no content." It has no effect when "the element does not generate a
/// principal box", when "its principal box is an internal table box", when
/// "its principal box is an internal ruby box", or when "its principal box
/// is a non-atomic inline-level box". `inline-size`
/// ([CSS Containment 3](https://drafts.csswg.org/css-contain-3/#containment-inline-size))
/// does the same on the inline axis alone, which is the horizontal one
/// here. A table caption is not an internal table box.
///
/// Callers only ask about boxes that size themselves (blocks, atomic
/// inlines, replaced boxes), so a non-atomic inline box never gets here.
extension ComputedStyle {
  /// Whether the box sizes its height as if it had no contents.
  var containsHeight: Bool { contain.size && isSizeContainable }

  /// Whether the box sizes its width as if it had no contents.
  var containsWidth: Bool { (contain.size || contain.inlineSize) && isSizeContainable }

  private var isSizeContainable: Bool {
    switch display {
    case .box: true
    case .contents, .none: false
    case .layoutInternal(let tablePart): tablePart == .tableCaption
    }
  }
}
