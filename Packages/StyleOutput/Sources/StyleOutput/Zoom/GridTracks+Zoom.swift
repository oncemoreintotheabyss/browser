extension GridTrackList: LengthScalable {
  func scaled(by factor: Double) -> Self {
    Self(components: components.scaled(by: factor))
  }
}

extension GridTrackListComponent: LengthScalable {
  func scaled(by factor: Double) -> Self {
    switch self {
    case .lineNames: self
    case .repetition(let repetition):
      .repetition(
        GridTrackRepetition(
          count: repetition.count, components: repetition.components.scaled(by: factor)))
    case .size(let size): .size(size.scaled(by: factor))
    }
  }
}

extension GridTrackSize: LengthScalable {
  func scaled(by factor: Double) -> Self {
    switch self {
    case .breadth(let breadth): .breadth(breadth.scaled(by: factor))
    case .fitContent(let limit): .fitContent(limit.scaled(by: factor))
    case .minmax(let minimum, let maximum):
      .minmax(minimum: minimum.scaled(by: factor), maximum: maximum.scaled(by: factor))
    }
  }
}

extension TrackBreadth: LengthScalable {
  func scaled(by factor: Double) -> Self {
    if case .length(let length) = self { .length(length.scaled(by: factor)) } else { self }
  }
}
