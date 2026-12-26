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
    case .gridTemplateAreas: areas(style.gridTemplateAreas)
    case .gridTemplateColumns: trackList(style.gridTemplateColumns, in: style)
    case .gridTemplateRows: trackList(style.gridTemplateRows, in: style)
    case .justifyItems: style.justifyItems.cssText
    case .justifySelf: style.justifySelf.cssText
    default: nil
    }
  }

  /// `grid-row`, `grid-column`, and `grid-area` from their longhands, in
  /// the shortest form that reads back the same, as
  /// `GridLineSpecifiedSerialization` writes it; `grid-template` as
  /// `GridTemplateSpecifiedSerialization` writes it.
  static func shorthandValue(of name: String, in style: ComputedStyle) -> String? {
    switch name {
    case "grid-area":
      lines([style.gridRowStart, style.gridColumnStart, style.gridRowEnd, style.gridColumnEnd])
    case "grid-column": lines([style.gridColumnStart, style.gridColumnEnd])
    case "grid-row": lines([style.gridRowStart, style.gridRowEnd])
    case "grid":
      GridShorthandSpecifiedSerialization.shorthandValue(
        template(in: style) + [
          tracks(style.gridAutoRows), tracks(style.gridAutoColumns),
          value(of: .gridAutoFlow, in: style) ?? "row",
        ])
    case "grid-template": GridTemplateSpecifiedSerialization.shorthandValue(template(in: style))
    default: nil
    }
  }

  /// `grid-template-rows`, `grid-template-columns`, and `grid-template-areas`.
  private static func template(in style: ComputedStyle) -> [String] {
    [
      trackList(style.gridTemplateRows, in: style),
      trackList(style.gridTemplateColumns, in: style), areas(style.gridTemplateAreas),
    ]
  }

  private static func lines(_ lines: [GridLine]) -> String {
    GridLineSpecifiedSerialization.shorthandValue(lines.map(line))
  }

  private static func tracks(_ tracks: [GridTrackSize]) -> String {
    tracks.isEmpty ? "none" : tracks.map(track).joined(separator: " ")
  }

  /// `grid-template-areas`: each row a string of its cells, `.` for a null one.
  static func areas(_ areas: GridTemplateAreas) -> String {
    guard !areas.rows.isEmpty else { return "none" }
    return areas.rows.map { row in
      CSSSerialization.string(row.map { $0 ?? "." }.joined(separator: " "))
    }.joined(separator: " ")
  }

  /// A track list as written, or, on a grid container, with its integer `repeat()`s written
  /// out (CSS Grid Layout 2, section 7.2.6, short of the used sizes, which need layout).
  private static func trackList(_ list: GridTrackList, in style: ComputedStyle) -> String {
    guard !list.components.isEmpty else { return "none" }
    guard case .box(_, .grid, _) = style.display, list.autoRepetition == nil else {
      return list.components.map(component).joined(separator: " ")
    }
    let names = list.lineNames(autoRepetitions: 0)
    var parts: [String] = []
    for (index, size) in list.sizes(autoRepetitions: 0).enumerated() {
      if !names[index].isEmpty { parts.append(lineNames(names[index])) }
      parts.append(track(size))
    }
    if let last = names.last, !last.isEmpty { parts.append(lineNames(last)) }
    return parts.joined(separator: " ")
  }

  private static func component(_ component: GridTrackListComponent) -> String {
    switch component {
    case .lineNames(let names): lineNames(names)
    case .size(let size): track(size)
    case .repetition(let repetition):
      repeatNotation(count: repetition.count, repetition.components.map(self.component))
    }
  }

  /// `repeat(count, components)`.
  static func repeatNotation(count: GridTrackRepetition.Count, _ components: [String]) -> String {
    let times =
      switch count {
      case .times(let times): String(times)
      case .autoFill: "auto-fill"
      case .autoFit: "auto-fit"
      }
    return "repeat(\(times), \(components.joined(separator: " ")))"
  }

  /// `[a b]`.
  static func lineNames(_ names: [String]) -> String {
    "[" + names.map(CSSSerialization.identifier).joined(separator: " ") + "]"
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
