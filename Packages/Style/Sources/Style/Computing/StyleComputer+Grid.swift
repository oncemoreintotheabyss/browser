import StyleOutput

extension StyleComputer {
  /// The grid properties: track lists with their lengths computed
  /// (percentages kept), placements and keywords as specified.
  func computeGrid(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    let context = lengths(of: style)
    switch (property, value) {
    case (.gridAutoColumns, .gridTracks(let tracks)):
      style.update(\.gridAutoColumns, to: tracks.map { track($0, context) })
    case (.gridAutoRows, .gridTracks(let tracks)):
      style.update(\.gridAutoRows, to: tracks.map { track($0, context) })
    case (.gridTemplateColumns, .gridTracks(let tracks)):
      style.update(\.gridTemplateColumns, to: tracks.map { track($0, context) })
    case (.gridTemplateRows, .gridTracks(let tracks)):
      style.update(\.gridTemplateRows, to: tracks.map { track($0, context) })
    case (.gridAutoFlow, .keyword(let keyword)):
      if let flow = GridAutoFlow(rawValue: keyword) { style.update(\.gridAutoFlow, to: flow) }
    case (.gridColumnEnd, .gridLine(let line)): style.update(\.gridColumnEnd, to: line)
    case (.gridColumnStart, .gridLine(let line)): style.update(\.gridColumnStart, to: line)
    case (.gridRowEnd, .gridLine(let line)): style.update(\.gridRowEnd, to: line)
    case (.gridRowStart, .gridLine(let line)): style.update(\.gridRowStart, to: line)
    case (.justifyItems, .keyword(let keyword)):
      if let value = ItemAlignment(rawValue: keyword) { style.update(\.justifyItems, to: value) }
    case (.justifySelf, .keyword(let keyword)):
      if let value = ItemAlignment(rawValue: keyword) { style.update(\.justifySelf, to: value) }
    default:
      break
    }
  }

  private func track(_ size: SpecifiedTrackSize, _ context: LengthContext) -> GridTrackSize {
    switch size {
    case .breadth(let breadth): .breadth(self.breadth(breadth, context))
    case .minmax(let minimum, let maximum):
      .minmax(minimum: breadth(minimum, context), maximum: breadth(maximum, context))
    case .fitContent(let limit): .fitContent(context.lengthPercentage(limit))
    }
  }

  private func breadth(_ breadth: SpecifiedTrackBreadth, _ context: LengthContext) -> TrackBreadth {
    switch breadth {
    case .length(let length): .length(context.lengthPercentage(length))
    case .flex(let fraction): .flex(fraction)
    case .minContent: .minContent
    case .maxContent: .maxContent
    case .auto: .auto
    }
  }
}
