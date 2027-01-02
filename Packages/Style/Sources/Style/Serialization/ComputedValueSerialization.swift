import StyleOutput

/// Computed values as CSS text, the way `getComputedStyle()` writes them
/// (CSSOM, "serialize a CSS component value"): lengths in `px`, colors as
/// `rgb()` or `rgba()`, keywords as CSS spells them.
public enum ComputedValueSerialization {
  /// The value of one property.
  public static func value(of property: StyleProperty, in style: ComputedStyle) -> String {
    switch property {
    case .backgroundColor: color(style.backgroundColor)
    case .backgroundAttachment, .backgroundClip, .backgroundImage, .backgroundOrigin,
      .backgroundPositionX, .backgroundPositionY, .backgroundRepeat, .backgroundSize,
      .objectPosition:
      BackgroundSerialization.value(of: property, in: style)
    case .borderBottomColor: color(style.borderBottomColor)
    case .borderLeftColor: color(style.borderLeftColor)
    case .borderRightColor: color(style.borderRightColor)
    case .borderTopColor: color(style.borderTopColor)
    case .color: color(style.color)
    case .boxShadow: shadows(style.boxShadow)
    case .textShadow: shadows(style.textShadow)
    case .textDecorationColor: color(style.textDecorationColor)
    case .webkitTextFillColor: color(style.webkitTextFillColor)
    case .floodColor: color(style.floodColor)
    case .lightingColor: color(style.lightingColor)
    case .floodOpacity: number(style.floodOpacity)
    case .colorInterpolationFilters: style.colorInterpolationFilters.rawValue
    case .borderBottomStyle: style.borderBottomStyle.rawValue
    case .borderLeftStyle: style.borderLeftStyle.rawValue
    case .borderRightStyle: style.borderRightStyle.rawValue
    case .borderTopStyle: style.borderTopStyle.rawValue
    case .borderBottomLeftRadius: radius(style.borderBottomLeftRadius)
    case .borderBottomRightRadius: radius(style.borderBottomRightRadius)
    case .borderTopLeftRadius: radius(style.borderTopLeftRadius)
    case .borderTopRightRadius: radius(style.borderTopRightRadius)
    case .borderBottomWidth: pixels(style.borderBottomWidth)
    case .borderLeftWidth: pixels(style.borderLeftWidth)
    case .borderRightWidth: pixels(style.borderRightWidth)
    case .borderTopWidth: pixels(style.borderTopWidth)
    case .bottom, .left, .marginBottom, .marginLeft, .marginRight, .marginTop, .right, .top,
      .paddingBottom, .paddingLeft, .paddingRight, .paddingTop, .height, .maxHeight,
      .maxWidth, .minHeight, .minWidth, .width:
      SizeSerialization.value(of: property, in: style)
    case .transform: TransformSerialization.computedValue(of: style.transform)
    case .transformOrigin: TransformSerialization.origin(style.transformOrigin)
    case .animationDelay: times(style.animationDelay)
    case .animationDuration: times(style.animationDuration)
    case .transitionDelay: times(style.transitionDelay)
    case .transitionDuration: times(style.transitionDuration)
    case .animationTimingFunction:
      EasingFunctionSerialization.value(of: style.animationTimingFunction)
    case .transitionTimingFunction:
      EasingFunctionSerialization.value(of: style.transitionTimingFunction)
    default:
      FlexSerialization.value(of: property, in: style)
        ?? GridSerialization.value(of: property, in: style)
        ?? KeywordSerialization.value(of: property, in: style)
    }
  }

  /// The resolved value of a shorthand, serialized from its longhands
  /// (CSSOM, section 9), for the shorthands that have one here: `grid-row`,
  /// `grid-column`, `grid-area`, `grid-template`, `grid`, `flex`, `flex-flow`, `margin`, `padding`, `inset`, `gap`,
  /// `grid-gap`, `overflow`, `place-content`, `place-items`, `place-self`, `white-space`,
  /// `text-wrap`, `text-decoration`, `vertical-align`, `font`, and `background-position`, and
  /// `word-wrap` and `font-width`, the names `StyleProperty` has under another name, and the
  /// other legacy name aliases of one longhand (`grid-row-gap`, `-webkit-align-items`). Nil for
  /// any other name.
  public static func value(ofShorthand name: String, in style: ComputedStyle) -> String? {
    if name == "background-position" { return BackgroundSerialization.position(in: style) }
    return GridSerialization.shorthandValue(of: name, in: style)
      ?? FlexSerialization.shorthandValue(of: name, in: style)
      ?? BoxShorthandSerialization.shorthandValue(of: name, in: style)
      ?? TextShorthandSerialization.shorthandValue(of: name, in: style)
      ?? FontShorthandSerialization.shorthandValue(of: name, in: style)
      ?? aliasValue(of: name, in: style)
  }

  /// The value of the longhand a legacy name alias stands for: a name whose definition sets
  /// one physical longhand of another name.
  private static func aliasValue(of name: String, in style: ComputedStyle) -> String? {
    guard let definition = PropertyRegistry.definition(named: name),
      definition.longhands.count == 1, case .physical(let property) = definition.longhands[0],
      property.rawValue != name
    else { return nil }
    return resolvedValue(of: property, in: style)
  }

  /// Every property whose value differs from its initial value, in
  /// alphabetical order, as `name: value` pairs.
  public static func changedProperties(of style: ComputedStyle) -> [(name: String, value: String)] {
    StyleProperty.allCases.compactMap { property in
      let text = value(of: property, in: style)
      guard text != value(of: property, in: .initial) else { return nil }
      return (property.rawValue, text)
    }
  }

  /// A number with no more digits than it needs: `8`, `21.44`, `0.5`.
  /// Shadows with every part written out, or `none`.
  static func shadows(_ shadows: [Shadow]) -> String {
    guard !shadows.isEmpty else { return "none" }
    return shadows.map { shadow in
      (shadow.isInset ? "inset " : "") + color(shadow.color) + " "
        + [shadow.offsetX, shadow.offsetY, shadow.blur, shadow.spread].map(pixels)
        .joined(separator: " ")
    }.joined(separator: ", ")
  }

  /// One value for a circular corner, two for an elliptical one.
  static func radius(_ radius: CornerRadius) -> String {
    let horizontal = lengthPercentage(radius.horizontal)
    guard radius.horizontal != radius.vertical else { return horizontal }
    return horizontal + " " + lengthPercentage(radius.vertical)
  }

  static func number(_ value: Double) -> String {
    if value == value.rounded(), abs(value) < 1e15 { return String(Int(value)) }
    let rounded = (value * 10_000).rounded() / 10_000
    var text = String(rounded)
    if text.hasSuffix(".0") { text.removeLast(2) }
    return text
  }

  /// Times in seconds, `1s, 0.5s`.
  static func times(_ seconds: [Double]) -> String {
    seconds.map { number($0) + "s" }.joined(separator: ", ")
  }

  static func pixels(_ value: Double) -> String {
    number(value) + "px"
  }

  static func lengthPercentage(_ value: LengthPercentage) -> String {
    switch value {
    case .calculation(let pixels, let percent):
      pixels < 0
        ? "calc(\(number(percent))% - \(self.pixels(-pixels)))"
        : "calc(\(number(percent))% + \(self.pixels(pixels)))"
    case .expression(let expression): ExpressionSerialization.text(of: expression, isTopLevel: true)
    case .length(let pixels): self.pixels(pixels)
    case .percentage(let percent): number(percent) + "%"
    }
  }

  /// CSSOM, "serialize a <color>": `rgb(r, g, b)` for an opaque sRGB
  /// color and `rgba(r, g, b, a)` otherwise, with each channel rounded to
  /// an integer from 0 to 255. A color not written in a legacy syntax is
  /// `color(srgb r g b)`, with ` / a` when it is not opaque (CSS Color 4,
  /// section 15.5).
  static func color(_ color: StyleColor) -> String {
    switch color {
    case .currentColor: "currentcolor"
    case .absolute(let absolute): self.color(absolute)
    }
  }

  static func color(_ color: AbsoluteColor) -> String {
    guard color.isLegacy else { return colorFunction(color) }
    let channels = [color.red, color.green, color.blue].map {
      String(Int((min(max($0, 0), 1) * 255).rounded()))
    }
    let rgb = channels.joined(separator: ", ")
    guard color.alpha < 1 else { return "rgb(\(rgb))" }
    return "rgba(\(rgb), \(number(alpha(color.alpha))))"
  }

  /// `color(srgb r g b)`, or `color(srgb r g b / a)`.
  ///
  /// https://drafts.csswg.org/css-color-4/#serializing-color-function-values
  private static func colorFunction(_ color: AbsoluteColor) -> String {
    let channels = [color.red, color.green, color.blue].map(number).joined(separator: " ")
    guard color.alpha < 1 else { return "color(srgb \(channels))" }
    return "color(srgb \(channels) / \(number(color.alpha)))"
  }

  /// The alpha as an 8-bit integer, like the channels, then serialized with
  /// two decimals when two round-trip to it and three otherwise: CSS Color
  /// 4, section 15.2, "serializing alpha values". `#00800080` has an alpha
  /// of 0.5, not 0.502.
  ///
  /// https://drafts.csswg.org/css-color-4/#serializing-alpha-values
  static func alpha(_ alpha: Double) -> Double {
    let integer = (min(max(alpha, 0), 1) * 255).rounded()
    // Multiplying by 255 and dividing by 100 keeps 2.55's products exact.
    let hundredths = (integer * 100 / 255).rounded()
    if (hundredths * 255 / 100).rounded() == integer { return hundredths / 100 }
    return (integer * 1000 / 255).rounded() / 1000
  }
}
