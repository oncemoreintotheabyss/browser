import StyleOutput

/// The grid properties as CSS text, `repeat()` written out.
enum GridSerialization {
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String? {
    switch property {
    case .gridAutoColumns: tracks(style.gridAutoColumns)
    case .gridAutoFlow: style.gridAutoFlow.rawValue
    case .gridAutoRows: tracks(style.gridAutoRows)
    case .gridColumnEnd: line(style.gridColumnEnd)
    case .gridColumnStart: line(style.gridColumnStart)
    case .gridRowEnd: line(style.gridRowEnd)
    case .gridRowStart: line(style.gridRowStart)
    case .gridTemplateColumns: tracks(style.gridTemplateColumns)
    case .gridTemplateRows: tracks(style.gridTemplateRows)
    case .justifyItems: style.justifyItems.rawValue
    case .justifySelf: style.justifySelf.rawValue
    default: nil
    }
  }

  private static func tracks(_ tracks: [GridTrackSize]) -> String {
    tracks.isEmpty ? "none" : tracks.map(track).joined(separator: " ")
  }

  private static func track(_ size: GridTrackSize) -> String {
    switch size {
    case .breadth(let breadth): self.breadth(breadth)
    case .minmax(let minimum, let maximum): "minmax(\(breadth(minimum)), \(breadth(maximum)))"
    case .fitContent(let limit):
      "fit-content(\(ComputedValueSerialization.lengthPercentage(limit)))"
    }
  }

  private static func breadth(_ breadth: TrackBreadth) -> String {
    switch breadth {
    case .length(let length): ComputedValueSerialization.lengthPercentage(length)
    case .flex(let fraction): ComputedValueSerialization.number(fraction) + "fr"
    case .minContent: "min-content"
    case .maxContent: "max-content"
    case .auto: "auto"
    }
  }

  private static func line(_ line: GridLine) -> String {
    switch line {
    case .auto: "auto"
    case .line(let number): String(number)
    case .span(let count): "span \(count)"
    }
  }
}
