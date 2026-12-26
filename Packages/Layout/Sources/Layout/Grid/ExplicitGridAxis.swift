import StyleOutput

/// The explicit grid on one axis: its tracks' sizes and the names of its lines.
///
/// [CSS Grid Layout 2, section 7.1](https://drafts.csswg.org/css-grid-2/#explicit-grids)
struct ExplicitGridAxis {
  /// The sizes `grid-template-rows` or `grid-template-columns` gives, each `repeat()` written out.
  let sizes: [GridTrackSize]
  /// The names of each line, from the first to the last: one more than there are tracks.
  let lineNames: [[String]]

  /// How many explicit tracks there are.
  var count: Int { lineNames.count - 1 }

  /// The explicit grid of a template, an `auto-fill` or `auto-fit` repetition repeated as
  /// many times as fit in `available`.
  init(template: GridTrackList, available: Double?, gap: Double) {
    let repetitions = template.autoRepetitions(available: available, gap: gap)
    sizes = template.sizes(autoRepetitions: repetitions)
    lineNames = template.lineNames(autoRepetitions: repetitions)
  }
}
