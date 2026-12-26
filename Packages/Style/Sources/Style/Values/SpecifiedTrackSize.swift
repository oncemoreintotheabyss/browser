import StyleOutput

/// A track sizing function as written, its lengths not yet computed: what
/// `StyleOutput.GridTrackSize` holds once they are.
public enum SpecifiedTrackSize: Sendable, Hashable {
  case breadth(SpecifiedTrackBreadth)
  case minmax(minimum: SpecifiedTrackBreadth, maximum: SpecifiedTrackBreadth)
  case fitContent(SpecifiedLength)

  /// Whether it is a `<fixed-size>`, which a list with `auto-fill` or `auto-fit` is limited to:
  /// a length, or `minmax()` with a length at either end (CSS Grid Layout 2, section 7.2.2).
  var isFixed: Bool {
    switch self {
    case .breadth(let breadth): breadth.isLength
    case .minmax(let minimum, let maximum): minimum.isLength || maximum.isLength
    case .fitContent: false
    }
  }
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

  var isLength: Bool {
    if case .length = self { true } else { false }
  }
}
