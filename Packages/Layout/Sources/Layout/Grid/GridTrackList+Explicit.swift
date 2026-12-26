import StyleOutput

extension GridTrackList {
  /// The explicit tracks' sizes, an `auto-fill` or `auto-fit` repetition written out once
  /// (working out how many fit is #871).
  var explicitSizes: [GridTrackSize] {
    sizes(autoRepetitions: 1)
  }
}
