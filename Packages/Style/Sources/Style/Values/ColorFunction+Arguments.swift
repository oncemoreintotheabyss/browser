import CSSParser

extension ColorFunction {
  /// The arguments of a color function: three channels and an optional
  /// alpha, in modern syntax (`r g b / a`) or legacy syntax (`r, g, b, a`).
  struct Arguments {
    var channels: [Component]
    var alpha: Component?
    var isLegacy: Bool

    /// Splits the function's arguments. Legacy syntax is recognized by its
    /// commas and does not allow `none` (CSS Color 4, section 4.1.2).
    init?(_ values: [CSSComponentValue]) {
      let items = values.filter { !$0.isWhitespace }
      isLegacy = items.contains { $0.tokenKind == .comma }
      var components: [Component] = []
      if isLegacy {
        for (index, item) in items.enumerated() {
          let isSeparator = index % 2 == 1
          if isSeparator {
            guard item.tokenKind == .comma else { return nil }
            continue
          }
          guard let component = Self.component(item), component != .none else { return nil }
          components.append(component)
        }
        guard items.count % 2 == 1, components.count == 3 || components.count == 4 else {
          return nil
        }
        channels = Array(components.prefix(3))
        alpha = components.count == 4 ? components[3] : nil
      } else {
        let slash = items.firstIndex { $0.tokenKind == .delimiter("/") }
        let channelItems = items[..<(slash ?? items.count)]
        channels = channelItems.compactMap(Self.component)
        guard channelItems.count == 3, channels.count == 3 else { return nil }
        if let slash {
          guard slash + 2 == items.count, let value = Self.component(items[slash + 1]) else {
            return nil
          }
          alpha = value
        }
      }
    }

    /// `<alpha-value>`: a number or a percentage, clamped to [0, 1] (section
    /// 4.2). Absent means opaque; `none` behaves as 0. Nil when the alpha is
    /// an angle.
    var alphaValue: Double? {
      switch alpha {
      case nil: 1
      case .some(.none): 0
      case .some(.number(let number)): ColorFunction.clampUnit(number)
      case .some(.percentage(let percent)): ColorFunction.clampUnit(percent / 100)
      case .some(.angle): nil
      }
    }

    private static func component(_ value: CSSComponentValue) -> Component? {
      if case .function(let function) = value, Calculation.isCalculation(function.name) {
        switch Calculation.evaluate(function.value) {
        case .number(let number): return .number(number)
        case .length(let length) where length.terms.isEmpty:
          return length.percentage.map(Component.percentage)
        default: return nil
        }
      }
      switch value.tokenKind {
      case .number(let number): return .number(number.value)
      case .percentage(let number): return .percentage(number.value)
      case .dimension(let number, let unit): return angle(number.value, unit: unit)
      case .identifier(let name) where name.lowercased() == "none": return Component.none
      default: return nil
      }
    }

    /// `<angle>` in degrees: CSS Values 4, section 7.1.
    private static func angle(_ value: Double, unit: String) -> Component? {
      switch unit.lowercased() {
      case "deg": .angle(value)
      case "grad": .angle(value * 360 / 400)
      case "rad": .angle(value * 180 / .pi)
      case "turn": .angle(value * 360)
      default: nil
      }
    }
  }
}
