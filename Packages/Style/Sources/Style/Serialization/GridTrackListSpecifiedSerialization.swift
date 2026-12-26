/// A declared track list as CSS text, for `element.style`: its line names, sizes, and
/// `repeat()`s as written, an empty `[]` left out.
enum GridTrackListSpecifiedSerialization {
  /// The list, `none` when it is empty, or nil when a length has no serialization here.
  static func value(_ components: [SpecifiedTrackListComponent]) -> String? {
    guard !components.isEmpty else { return "none" }
    let parts = components.map(component)
    guard parts.allSatisfy({ $0 != nil }) else { return nil }
    return parts.compactMap(\.self).joined(separator: " ")
  }

  private static func component(_ component: SpecifiedTrackListComponent) -> String? {
    switch component {
    case .lineNames(let names): return GridSerialization.lineNames(names)
    case .size(let size): return self.size(size)
    case .repetition(let count, let components):
      let parts = components.map(self.component)
      guard parts.allSatisfy({ $0 != nil }) else { return nil }
      return GridSerialization.repeatNotation(count: count, parts.compactMap(\.self))
    }
  }

  static func size(_ size: SpecifiedTrackSize) -> String? {
    switch size {
    case .breadth(let breadth): return self.breadth(breadth)
    case .minmax(let minimum, let maximum):
      guard let minimum = breadth(minimum), let maximum = breadth(maximum) else { return nil }
      return "minmax(\(minimum), \(maximum))"
    case .fitContent(let limit):
      return SpecifiedValueSerialization.length(limit).map { "fit-content(\($0))" }
    }
  }

  private static func breadth(_ breadth: SpecifiedTrackBreadth) -> String? {
    switch breadth {
    case .length(let length): SpecifiedValueSerialization.length(length)
    case .flex(let fraction): SpecifiedValueSerialization.number(fraction) + "fr"
    case .minContent: "min-content"
    case .maxContent: "max-content"
    case .auto: "auto"
    }
  }
}
