import StyleOutput

/// One part of a track list as written, its lengths not yet computed: what
/// `StyleOutput.GridTrackListComponent` holds once they are.
public enum SpecifiedTrackListComponent: Sendable, Hashable {
  /// `[a b]`, never empty: an empty `[]` is dropped.
  case lineNames([String])
  case size(SpecifiedTrackSize)
  /// `repeat()`, whose components are line names and sizes only.
  case repetition(count: GridTrackRepetition.Count, components: [SpecifiedTrackListComponent])
}
