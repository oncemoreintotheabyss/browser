import CSSParser
import StyleOutput

/// The grid properties as CSS text, `repeat()` written out.
enum GridSerialization {
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String? {
    switch property {
    case .gridAutoColumns: tracks(style.gridAutoColumns)
    case .gridAutoFlow:
      autoFlow(
        isColumn: [.column, .columnDense].contains(style.gridAutoFlow),
        isDense: [.columnDense, .rowDense].contains(style.gridAutoFlow))
    case .gridAutoRows: tracks(style.gridAutoRows)
    case .gridColumnEnd: line(style.gridColumnEnd)
    case .gridColumnStart: line(style.gridColumnStart)
    case .gridRowEnd: line(style.gridRowEnd)
    case .gridRowStart: line(style.gridRowStart)
    case .gridTemplateColumns: tracks(style.gridTemplateColumns)
    case .gridTemplateRows: tracks(style.gridTemplateRows)
    case .justifyItems: style.justifyItems.cssText
    case .justifySelf: style.justifySelf.cssText
    default: nil
    }
  }

  /// `grid-row`, `grid-column`, and `grid-area` from their longhands, in
  /// the shortest form: an `auto` line at the end is left out (CSS Grid
  /// Layout 2, section 8.4, where a line left out is `auto` when the one
  /// it would copy is not a name).
  static func shorthandValue(of name: String, in style: ComputedStyle) -> String? {
    switch name {
    case "grid-area":
      lines([style.gridRowStart, style.gridColumnStart, style.gridRowEnd, style.gridColumnEnd])
    case "grid-column": lines([style.gridColumnStart, style.gridColumnEnd])
    case "grid-row": lines([style.gridRowStart, style.gridRowEnd])
    default: nil
    }
  }

  private static func lines(_ lines: [GridLine]) -> String {
    var lines = lines
    while lines.count > 1, lines.last == .auto { lines.removeLast() }
    return lines.map(line).joined(separator: " / ")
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

  /// `grid-auto-flow`: the direction, then `dense`, with `row` left out beside `dense`.
  static func autoFlow(isColumn: Bool, isDense: Bool) -> String {
    switch (isColumn, isDense) {
    case (true, true): "column dense"
    case (true, false): "column"
    case (false, true): "dense"
    case (false, false): "row"
    }
  }

  static func line(_ line: GridLine) -> String {
    switch line {
    case .auto: "auto"
    case .line(let number): String(number)
    case .span(let count): "span \(count)"
    case .named(let name, nil): CSSSerialization.identifier(name)
    case .named(let name, let number?): "\(number) \(CSSSerialization.identifier(name))"
    case .namedSpan(let name, 1): "span \(CSSSerialization.identifier(name))"
    case .namedSpan(let name, let count): "span \(count) \(CSSSerialization.identifier(name))"
    }
  }
}
