import StyleOutput

/// A track sizing function as written, its lengths not yet computed: what
/// `StyleOutput.GridTrackSize` holds once they are.
public enum SpecifiedTrackSize: Sendable, Hashable {
  case breadth(SpecifiedTrackBreadth)
  case minmax(minimum: SpecifiedTrackBreadth, maximum: SpecifiedTrackBreadth)
  case fitContent(SpecifiedLength)
}

/// A track breadth as written: what `StyleOutput.TrackBreadth` holds once
/// its length is computed.
public enum SpecifiedTrackBreadth: Sendable, Hashable {
  case length(SpecifiedLength)
  case flex(Double)
  case minContent
  case maxContent
  case auto

  var isFlexible: Bool {
    if case .flex = self { true } else { false }
  }
}
