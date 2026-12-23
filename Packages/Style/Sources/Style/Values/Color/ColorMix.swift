import CSSParser

/// `color-mix()`: CSS Color 5, section 3, with the percentages normalized
/// as CSS Values 5, section 6.1, says, and each pair of colors
/// interpolated as CSS Color 4, section 13, says.
enum ColorMix {
  /// One color and its percentage, if written.
  struct Item {
    var color: ColorValue
    var percentage: Double?
  }

  static func parse(_ function: CSSFunction) -> ColorValue? {
    var arguments = splitArguments(function.value)
    var method = ColorInterpolation.Method(space: .oklab, hue: .shorter)
    if let first = arguments.first, case .identifier(let name) = first.first?.tokenKind,
      name.lowercased() == "in"
    {
      guard let parsed = ColorInterpolation.Method(parsing: first.dropFirst()) else { return nil }
      method = parsed
      arguments.removeFirst()
    }
    guard !arguments.isEmpty else { return nil }
    var items: [Item] = []
    for argument in arguments {
      guard let item = item(argument) else { return nil }
      items.append(item)
    }
    return mix(items, method: method)
  }

  /// The arguments, split at top-level commas, without white space.
  private static func splitArguments(_ values: [CSSComponentValue]) -> [[CSSComponentValue]] {
    var arguments: [[CSSComponentValue]] = [[]]
    for value in values where !value.isWhitespace {
      if value.tokenKind == .comma {
        arguments.append([])
      } else {
        arguments[arguments.count - 1].append(value)
      }
    }
    return arguments
  }

  /// `<color> && <percentage [0,100]>?`.
  private static func item(_ values: [CSSComponentValue]) -> Item? {
    switch values.count {
    case 1:
      return ColorParser.value(values[0]).map { Item(color: $0, percentage: nil) }
    case 2:
      if let color = ColorParser.value(values[0]), let percent = percentage(values[1]) {
        return Item(color: color, percentage: percent)
      }
      if let percent = percentage(values[0]), let color = ColorParser.value(values[1]) {
        return Item(color: color, percentage: percent)
      }
      return nil
    default:
      return nil
    }
  }

  private static func percentage(_ value: CSSComponentValue) -> Double? {
    switch value {
    case .token(let token):
      guard case .percentage(let number) = token.kind, (0...100).contains(number.value) else {
        return nil
      }
      return number.value
    case .function(let function):
      // A math function is clamped to the range (CSS Values 4, section
      // 10.12), not invalid outside it.
      guard case .percentage(let number) = Calculation.component(function) else { return nil }
      return min(max(number, 0), 100)
    case .block:
      return nil
    }
  }

  /// "Calculate a color-mix()" (CSS Color 5, section 3.3).
  static func mix(_ written: [Item], method: ColorInterpolation.Method) -> ColorValue {
    let (items, leftover) = normalized(written)
    var stack = Array(items.reversed())
    while stack.count >= 2 {
      let first = stack.removeLast()
      let second = stack.removeLast()
      let combined = (first.percentage ?? 0) + (second.percentage ?? 0)
      let progress = combined > 0 ? (second.percentage ?? 0) / combined : 0.5
      let color = ColorInterpolation.interpolate(
        first.color, second.color, progress: progress, method: method)
      stack.append(Item(color: color, percentage: combined))
    }
    var color = ColorInterpolation.converted(stack[0].color, to: method.space)
    color.alpha = color.alpha.map { $0 * (1 - leftover / 100) }
    // A mix is never in a legacy syntax, even of one legacy color.
    color.isLegacy = false
    return color
  }

  /// "Normalize mix percentages" with forced normalization (CSS Values 5,
  /// section 6.1): omitted percentages share what the written ones leave,
  /// and all are scaled to sum to 100%. The leftover is what they summed
  /// to below 100%.
  static func normalized(_ items: [Item]) -> (items: [Item], leftover: Double) {
    let written = items.compactMap(\.percentage)
    let specifiedSum = min(written.reduce(0, +), 100)
    let omitted = items.count - written.count
    var result = items.map { item in
      var filled = item
      filled.percentage = item.percentage ?? (100 - specifiedSum) / Double(omitted)
      return filled
    }
    let total = result.reduce(0) { $0 + ($1.percentage ?? 0) }
    if total > 0 {
      for index in result.indices {
        result[index].percentage = (result[index].percentage ?? 0) * 100 / total
      }
    }
    return (result, total < 100 ? 100 - total : 0)
  }
}
