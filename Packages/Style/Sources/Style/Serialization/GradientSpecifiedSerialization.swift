import CSSParser
import Infra

/// A gradient function of a valid declaration as `element.style` writes it, from its component
/// values: the parts at their defaults left out (a radial gradient's `ellipse` and
/// `farthest-corner`, and `circle` when one radius says it), a corner's sides horizontal first,
/// a position as `BackgroundSpecifiedSerialization` writes it, colors as
/// `SpecifiedComponent.color(_:)` writes them, and a zero length as `0px`, as browsers write it.
///
/// https://drafts.csswg.org/css-images-4/#gradients
enum GradientSpecifiedSerialization {
  /// The gradient, or nil for another function or one with a part this cannot write.
  static func gradient(_ function: CSSFunction) -> String? {
    let name = function.name.asciiLowercased()
    let kind = name.hasPrefix("repeating-") ? String(name.dropFirst("repeating-".count)) : name
    let groups = function.value.filter { !$0.isWhitespace }
      .split { $0.tokenKind == .comma }.map(Array.init)
    guard let first = groups.first, let firstComponent = first.first else { return nil }
    var parts: [String] = []
    var stopGroups = groups[...]
    if !isColor(firstComponent) {
      guard let prelude = prelude(of: kind, first) else { return nil }
      if !prelude.isEmpty { parts.append(prelude) }
      stopGroups = stopGroups.dropFirst()
    }
    for group in stopGroups {
      guard let stop = stop(group, isAngular: kind == "conic-gradient") else { return nil }
      parts.append(stop)
    }
    return name + "(" + parts.joined(separator: ", ") + ")"
  }

  /// The part before the color stops, empty when every part of it is at its default.
  private static func prelude(of kind: String, _ group: [CSSComponentValue]) -> String? {
    switch kind {
    case "conic-gradient": conicPrelude(group[...])
    case "linear-gradient": linearPrelude(group)
    case "radial-gradient": radialPrelude(group)
    default: nil
    }
  }

  /// `to` and a side or a corner, its horizontal side first, or an angle.
  private static func linearPrelude(_ group: [CSSComponentValue]) -> String? {
    guard keyword(group[0]) == "to" else { return group.count == 1 ? angle(group[0]) : nil }
    let sides = group.dropFirst().compactMap(keyword)
    let horizontal = sides.filter { $0 == "left" || $0 == "right" }
    let vertical = sides.filter { $0 == "top" || $0 == "bottom" }
    return "to " + (horizontal + vertical).joined(separator: " ")
  }

  /// The shape and size, then `at` and the position.
  private static func radialPrelude(_ group: [CSSComponentValue]) -> String? {
    let atIndex = group.firstIndex { keyword($0) == "at" } ?? group.endIndex
    var shape: String?
    var extent: String?
    var radii: [String] = []
    for component in group[..<atIndex] {
      switch keyword(component) {
      case "circle", "ellipse": shape = keyword(component)
      case let other?: extent = other
      case nil:
        guard let radius = SpecifiedComponent.length(component) else { return nil }
        radii.append(radius)
      }
    }
    var words = radii
    if radii.isEmpty {
      if shape == "circle" { words.append("circle") }
      if let extent, extent != "farthest-corner" { words.append(extent) }
    }
    guard let position = at(group[atIndex...]) else { return nil }
    return (words + position).joined(separator: " ")
  }

  /// `from` and an angle, then `at` and the position.
  private static func conicPrelude(_ group: ArraySlice<CSSComponentValue>) -> String? {
    var words: [String] = []
    var rest = group
    if let first = rest.first, keyword(first) == "from" {
      guard rest.count >= 2, let from = angle(rest[rest.startIndex + 1]) else { return nil }
      words.append("from " + from)
      rest = rest.dropFirst(2)
    }
    guard let position = at(rest) else { return nil }
    return (words + position).joined(separator: " ")
  }

  /// `at` and the position as a list of one word, empty when there is no `at`, or nil when
  /// what follows is not a position.
  private static func at(_ components: ArraySlice<CSSComponentValue>) -> [String]? {
    guard let first = components.first else { return [] }
    guard keyword(first) == "at",
      let position = BackgroundSpecifiedSerialization.position(of: Array(components.dropFirst()))
    else { return nil }
    return ["at " + position]
  }

  /// A color stop, its color then its positions, or a hint, a position alone.
  private static func stop(_ group: [CSSComponentValue], isAngular: Bool) -> String? {
    var words: [String] = []
    for (index, component) in group.enumerated() {
      if index == 0, isColor(component) {
        guard let color = SpecifiedComponent.color(component) else { return nil }
        words.append(color)
        continue
      }
      let position = isAngular ? angularPosition(component) : SpecifiedComponent.length(component)
      guard let position else { return nil }
      words.append(position)
    }
    return words.isEmpty ? nil : words.joined(separator: " ")
  }

  /// A conic gradient's stop position: a percentage or an angle.
  private static func angularPosition(_ component: CSSComponentValue) -> String? {
    if case .percentage(let value) = component.tokenKind {
      return SpecifiedValueSerialization.number(value.value) + "%"
    }
    return angle(component)
  }

  /// An `<angle>`: its unit in lowercase, a zero without a unit as `0deg`, a math function
  /// simplified.
  private static func angle(_ component: CSSComponentValue) -> String? {
    if case .function = component { return MathFunctionSerialization.specifiedValue(of: component) }
    switch component.tokenKind {
    case .dimension(let value, let unit):
      return SpecifiedValueSerialization.number(value.value) + unit.asciiLowercased()
    case .number(let value) where value.value == 0: return "0deg"
    default: return nil
    }
  }

  private static func isColor(_ component: CSSComponentValue) -> Bool {
    var cursor = ValueCursor([component])
    return cursor.consumeColor() != nil && cursor.isAtEnd
  }

  private static func keyword(_ component: CSSComponentValue) -> String? {
    if case .identifier(let name) = component.tokenKind { name.asciiLowercased() } else { nil }
  }
}
