import CSSParser

extension ColorFunction {
  /// The arguments of a color function: an origin color for relative color
  /// syntax, a color space for `color()`, three channels, and an optional
  /// alpha, in modern syntax (`r g b / a`) or legacy syntax (`r, g, b, a`).
  struct Arguments {
    var origin: ColorValue?
    var space: ColorSpace?
    var channels: [Component] = []
    var alpha: Component?
    var isLegacy = false

    /// Splits the function's arguments. `color()` names its space first;
    /// otherwise `space` is the function's own. Legacy syntax is
    /// recognized by its commas and allows neither `none` nor an origin
    /// (CSS Color 4, section 4.1.2; CSS Color 5, section 4.2).
    init?(_ values: [CSSComponentValue], space functionSpace: ColorSpace?) {
      var items = values.filter { !$0.isWhitespace }[...]
      if case .identifier(let name) = items.first?.tokenKind, name.lowercased() == "from" {
        items.removeFirst()
        guard let originValue = items.popFirst(), let color = ColorParser.value(originValue) else {
          return nil
        }
        origin = color
      }
      if functionSpace == nil {
        guard case .identifier(let name) = items.popFirst()?.tokenKind,
          let named = ColorSpace.named(name)
        else { return nil }
        space = named
      } else {
        space = functionSpace
      }
      guard let space else { return nil }
      isLegacy = items.contains { $0.tokenKind == .comma }
      guard !(isLegacy && origin != nil) else { return nil }
      // `rgb()` is the one function whose space is sRGB; `color(srgb ...)`
      // is not, and keeps 0 to 1.
      let scale = functionSpace == .sRGB ? 255.0 : 1
      let keywords = Self.keywords(of: origin, in: space, scale: scale)
      let parsed = isLegacy ? legacy(Array(items), keywords) : modern(Array(items), keywords)
      guard parsed else { return nil }
      if case .angle = alpha { return nil }
    }

    private mutating func legacy(_ items: [CSSComponentValue], _ keywords: [String: Double?])
      -> Bool
    {
      var components: [Component] = []
      for (index, item) in items.enumerated() {
        if index % 2 == 1 {
          guard item.tokenKind == .comma else { return false }
          continue
        }
        guard let component = Self.component(item, keywords), component != .none else {
          return false
        }
        components.append(component)
      }
      guard items.count % 2 == 1, components.count == 3 || components.count == 4 else {
        return false
      }
      channels = Array(components.prefix(3))
      alpha = components.count == 4 ? components[3] : nil
      return true
    }

    private mutating func modern(_ items: [CSSComponentValue], _ keywords: [String: Double?])
      -> Bool
    {
      let slash = items.firstIndex { $0.tokenKind == .delimiter("/") }
      let channelItems = items[..<(slash ?? items.count)]
      channels = channelItems.compactMap { Self.component($0, keywords) }
      guard channelItems.count == 3, channels.count == 3 else { return false }
      if let slash {
        guard slash + 2 == items.count, let value = Self.component(items[slash + 1], keywords)
        else { return false }
        alpha = value
      } else if let origin {
        alpha = origin.alpha.map(Component.number) ?? Component.none
      }
      return true
    }

    /// The component keywords of relative color syntax: the origin's
    /// components in `space`, as numbers (CSS Color 5, section 4.2), nil
    /// for a missing one. `rgb()` gives them from 0 to 255.
    private static func keywords(of origin: ColorValue?, in space: ColorSpace, scale: Double)
      -> [String: Double?]
    {
      guard let origin else { return [:] }
      // Converted keeping missing components missing, as interpolation
      // does (CSS Color 4, section 13.4).
      let converted = ColorInterpolation.converted(origin, to: space)
      var keywords: [String: Double?] = ["alpha": converted.alpha]
      for (index, name) in space.componentKeywords.enumerated() {
        let value = converted.components[index]
        // `updateValue`, since assigning nil through the subscript would
        // remove the keyword instead of making it missing.
        keywords.updateValue(
          index == space.hueIndex ? value.map(PolarColor.normalizedHue) : value.map { $0 * scale },
          forKey: name)
      }
      return keywords
    }

    /// `<alpha-value>`: a number or a percentage, clamped to [0, 1] (CSS
    /// Color 4, section 4.2). Absent means opaque; nil is missing (`none`).
    var alphaValue: Double? {
      switch alpha {
      case nil: 1
      case .some(.none), .some(.angle): nil
      case .some(.number(let number)): ColorFunction.clampUnit(number)
      case .some(.percentage(let percent)): ColorFunction.clampUnit(percent / 100)
      }
    }

    private static func component(_ value: CSSComponentValue, _ keywords: [String: Double?])
      -> Component?
    {
      if case .function(let function) = value {
        return Calculation.component(function, keywords: keywords.mapValues { $0 ?? 0 })
      }
      switch value.tokenKind {
      case .number(let number): return .number(number.value)
      case .percentage(let number): return .percentage(number.value)
      case .dimension(let number, let unit):
        guard let (type, factor) = DimensionUnit.canonical(unit), type == .angle else { return nil }
        return .angle(number.value * factor)
      case .identifier(let name):
        let lowercased = name.lowercased()
        if lowercased == "none" { return Component.none }
        guard let keyword = keywords[lowercased] else { return nil }
        return keyword.map(Component.number) ?? Component.none
      default: return nil
      }
    }
  }
}
