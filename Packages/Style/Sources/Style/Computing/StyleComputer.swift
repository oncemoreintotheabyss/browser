import CSSParser
import StyleOutput

/// Turns an element's cascaded values into computed values: CSS Cascading
/// and Inheritance 5, section 4 ("Value Processing") and section 7
/// ("Defaulting"), with each property's "Computed value" line.
struct StyleComputer {
  /// The parent's computed values; for the root element, the initial ones.
  var parent: ComputedElement
  /// The root element's font size and line height, for `rem` and `rlh`;
  /// nil while computing the root element itself.
  var root: (fontSize: Double, lineHeight: Double)?
  var environment: MediaEnvironment
  var isRoot: Bool
  /// The display of the nearest ancestor that makes a box (skipping
  /// `display: contents`), for blockifying flex and grid items.
  var containerDisplay: Display?

  /// The order properties are computed in: those others depend on first.
  /// `font-size` is what `em` means everywhere else, `line-height` is what
  /// `lh` means, and `color` is what `currentcolor` means.
  /// The properties whose relative lengths are the parent's font's
  /// (CSS Values 4, section 6.1.1).
  static let fontProperties: Set<StyleProperty> = [
    .fontFamily, .fontSize, .fontStretch, .fontStyle, .fontWeight,
  ]

  static let order: [StyleProperty] =
    [.fontSize, .fontFamily, .fontStretch, .fontStyle, .fontWeight, .lineHeight, .color]
    + StyleProperty.allCases.filter {
      ![.fontSize, .fontFamily, .fontStretch, .fontStyle, .fontWeight, .lineHeight, .color]
        .contains($0)
    }

  func compute(_ cascaded: [PropertyID: DeclaredValue]) -> ComputedElement {
    let customProperties = computeCustomProperties(cascaded)
    var values: [StyleProperty: DeclaredValue] = [:]
    var content = GeneratedContent.normal
    for (id, declared) in cascaded {
      switch id {
      case .physical(let property): values[property] = declared
      case .content: content = computedContent(substituted(declared, customProperties))
      case .custom, .logical: break
      }
    }
    var style = ComputedStyle(inheritingFrom: parent.style)
    for property in Self.order {
      guard let declared = values[property] else { continue }
      // Substituted in order, so that `currentcolor` inside a color
      // function is the element's computed `color` (its parent's in
      // `color` itself), and relative lengths are the element's font's.
      let value = substituted(
        declared, customProperties,
        element: ElementContext(
          currentColor: property == .color ? parent.style.color : style.color,
          lengths: Self.fontProperties.contains(property) ? parentLengths : lengths(of: style)))
      values[property] = value
      apply(value, to: property, in: &style)
    }
    adjust(&style, cascaded: values)
    return ComputedElement(style: style, customProperties: customProperties, content: content)
  }

  /// `content` is not inherited: `inherit` takes the parent's, anything
  /// else that is not a value is `normal`.
  private func computedContent(_ value: DeclaredValue) -> GeneratedContent {
    switch value {
    case .specified(.content(let content)): content
    case .cssWide(.inherit): parent.content
    default: .normal
    }
  }

  private func apply(
    _ value: DeclaredValue, to property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch value {
    case .cssWide(.inherit):
      PropertyCopier.copy(property, from: parent.style, to: &style)
    case .cssWide(.unset) where property.isInherited:
      PropertyCopier.copy(property, from: parent.style, to: &style)
    case .cssWide:
      applyInitial(property, to: &style)
    case .specified(let specified):
      computeValue(specified, for: property, in: &style)
    case .unparsed:
      // Substitution already turned these into one of the other cases.
      break
    }
  }

  /// The initial value. A border width's is `medium`: the style's initial
  /// value is `none`, so `StyleOutput` starts widths at 0, but a width
  /// reset with `initial` next to a visible style is 3 pixels.
  private func applyInitial(_ property: StyleProperty, to style: inout ComputedStyle) {
    if BorderWidths.sides.contains(where: { $0.width == property }) {
      computeValue(.keyword("medium"), for: property, in: &style)
    } else {
      PropertyCopier.copy(property, from: .initial, to: &style)
    }
  }

  // MARK: - Lengths

  /// Lengths in `font-size` and the other font properties, which resolve
  /// against the parent's font (CSS Values 4, section 6.1.1).
  var parentLengths: LengthContext {
    let fontSize = parent.style.fontSize
    return LengthContext(
      fontSize: fontSize,
      rootFontSize: root?.fontSize ?? ComputedStyle.initial.fontSize,
      lineHeight: Self.lineHeightPixels(parent.style),
      rootLineHeight: root?.lineHeight ?? Self.lineHeightPixels(.initial),
      viewportWidth: environment.width,
      viewportHeight: environment.height
    )
  }

  /// Lengths everywhere else: against the element's own font size and
  /// line height, and the root element's for `rem` and `rlh`.
  func lengths(of style: ComputedStyle) -> LengthContext {
    let lineHeight = Self.lineHeightPixels(style)
    return LengthContext(
      fontSize: style.fontSize,
      rootFontSize: root?.fontSize ?? style.fontSize,
      lineHeight: lineHeight,
      rootLineHeight: root?.lineHeight ?? lineHeight,
      viewportWidth: environment.width,
      viewportHeight: environment.height,
      isHorizontal: style.writingMode == .horizontalTopToBottom
    )
  }

  /// `line-height` as a length; `normal` uses the fallback font metrics.
  static func lineHeightPixels(_ style: ComputedStyle) -> Double {
    style.lineHeight.resolved(fontSize: style.fontSize)
      ?? style.fontSize * FontMetrics.fallback.normalLineHeight
  }
}
