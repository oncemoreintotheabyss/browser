import CSSParser
import StyleOutput

/// Turns an element's cascaded values into computed values: CSS Cascading
/// and Inheritance 5, section 4 ("Value Processing") and section 7
/// ("Defaulting"), with each property's "Computed value" line.
struct StyleComputer {
  /// The parent's computed values; for the root element, the initial ones.
  var parent: ComputedElement
  /// The root element's font, for `rem`, `rlh`, and the other root units;
  /// nil while computing the root element itself.
  var root: RootFont?
  var environment: MediaEnvironment
  var isRoot: Bool
  /// The display of the nearest ancestor that makes a box (skipping
  /// `display: contents`), for blockifying flex and grid items.
  var containerDisplay: Display?
  /// Where real font metrics come from; nil for the fallbacks.
  var fontMetrics: FontMetricsTable?
  /// The metrics of the element's own font, once its font properties are
  /// computed.
  var metrics = FontMetrics.fallback
  /// The page's supported color schemes, from its `meta name=color-scheme`
  /// (HTML, section 4.2.5.4): what `color-scheme: normal` supports.
  var pageColorSchemes = ColorSchemeValue.normal
  /// The system colors the page sets for its links.
  var linkColors = LinkColors()
  /// The element's used color scheme, once its `color-scheme` is computed.
  var usedColorScheme = ColorScheme.light
  /// The element's place among its siblings, when something may ask for
  /// it with `sibling-index()` or `sibling-count()`.
  var treeCounting: TreeCounting?

  /// The root element's font size, line height, and font metrics.
  struct RootFont {
    var fontSize: Double
    var lineHeight: Double
    var metrics: FontMetrics
  }

  /// The properties whose relative lengths are the parent's font's
  /// (CSS Values 4, section 6.1.1).
  static let fontProperties: Set<StyleProperty> = [
    .fontFamily, .fontSize, .fontStretch, .fontStyle, .fontWeight,
  ]

  /// The order properties are computed in: those others depend on first.
  /// `font-size` is what `em` means everywhere else, `line-height` is what
  /// `lh` means, and `color` is what `currentcolor` means. `math-depth`
  /// comes before `font-size`, which `font-size: math` scales by.
  static let order: [StyleProperty] =
    leadingOrder + StyleProperty.allCases.filter { !leadingOrder.contains($0) }

  private static let leadingOrder: [StyleProperty] = [
    .mathDepth, .fontSize, .fontFamily, .fontStretch, .fontStyle, .fontWeight, .lineHeight, .color,
  ]

  func compute(_ cascaded: [PropertyID: DeclaredValue]) -> ComputedElement {
    let customProperties = computeCustomProperties(cascaded)
    var values: [StyleProperty: DeclaredValue] = [:]
    var computed = ComputedElement(
      style: .initial, customProperties: customProperties, content: .normal,
      colorScheme: parent.colorScheme, speech: parent.speech.inherited)
    for (id, declared) in cascaded {
      switch id {
      case .physical(let property): values[property] = declared
      case .custom, .logical: break
      default: computeOwnProperty(id, substituted(declared, customProperties), into: &computed)
      }
    }
    var style = ComputedStyle(inheritingFrom: parent.style)
    // `justify-items`' initial value, `legacy`, takes a legacy value from the parent.
    if parent.style.justifyItems.isLegacy { style.justifyItems = initialJustifyItems }
    var computer = self
    computer.usedColorScheme = usedColorScheme(of: computed.colorScheme)
    computed.usedColorScheme = computer.usedColorScheme
    if isRoot {
      // `color`'s initial value is `CanvasText`, which the root inherits
      // from nothing.
      computer.applyInitial(.color, to: &style)
    }
    for property in Self.order {
      // The font properties come first; from `line-height` on, the font
      // is known.
      if property == .lineHeight { computer.metrics = computer.metrics(of: style) }
      guard let declared = values[property] else { continue }
      // Substituted in order, so that `currentcolor` inside a color
      // function is the element's computed `color` (its parent's in
      // `color` itself), and relative lengths are the element's font's.
      let lengths =
        Self.fontProperties.contains(property)
        ? computer.parentLengths : computer.lengths(of: style)
      let value = computer.substituted(
        declared, customProperties,
        element: ElementContext(
          currentColor: property == .color ? parent.style.color : style.color,
          colorScheme: computer.usedColorScheme, linkColors: linkColors,
          lengths: lengths, treeCounting: treeCounting))
      values[property] = value
      computer.apply(value, to: property, in: &style)
    }
    computer.adjust(&style, cascaded: values)
    computed.style = style
    computer.computeTimelines(cascaded, customProperties, into: &computed)
    return computed
  }

  /// The scroll-driven animation properties, once the element's font is
  /// known, so that their lengths can be made absolute.
  private func computeTimelines(
    _ cascaded: [PropertyID: DeclaredValue], _ customProperties: [String: [CSSComponentValue]],
    into computed: inout ComputedElement
  ) {
    let lengths = lengths(of: computed.style)
    for (id, declared) in cascaded {
      guard case .uncarried(let property) = id, TimelineValues.longhands[property.name] != nil
      else { continue }
      TimelineComputation.compute(
        property.name, substituted(declared, customProperties), parent: parent.timelines,
        lengths: lengths, into: &computed.timelines)
    }
  }

  /// The properties Style keeps for itself: `content`, which does not
  /// inherit (`inherit` takes the parent's, anything else that is not a
  /// value is the initial value), and `color-scheme`.
  private func computeOwnProperty(
    _ id: PropertyID, _ value: DeclaredValue, into computed: inout ComputedElement
  ) {
    let isInherit = value == .cssWide(.inherit)
    switch id {
    case .colorScheme:
      // Inherited: `inherit` and `unset` keep the parent's, which the
      // element already has.
      if case .specified(.colorScheme(let scheme)) = value {
        computed.colorScheme = scheme
      } else if value == .cssWide(.initial) {
        computed.colorScheme = .normal
      }
    case .content:
      if case .specified(.content(let content)) = value {
        computed.content = content
      } else {
        computed.content = isInherit ? parent.content : .normal
      }
    case .uncarried(PageProperty.property):
      computed.page = pageName(value, isInherit: isInherit)
    case .uncarried(let property):
      SpeechComputation.compute(
        property.name, value, parent: parent.speech, into: &computed.speech)
    default:
      break
    }
  }

  /// `page`, which does not inherit: `inherit` takes the parent's, and
  /// anything else that is not a name is `auto`.
  private func pageName(_ value: DeclaredValue, isInherit: Bool) -> PageName {
    if case .specified(.customIdent(let name)) = value { return .named(name) }
    return isInherit ? parent.page : .auto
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
  /// reset with `initial` next to a visible style is 3 pixels. `color`'s is
  /// `CanvasText` in the used color scheme.
  private func applyInitial(_ property: StyleProperty, to style: inout ComputedStyle) {
    if property == .color, let text = SystemColors.color(named: "canvastext", in: usedColorScheme) {
      style.color = text
    } else if BorderWidths.sides.contains(where: { $0.width == property }) {
      computeValue(.keyword("medium"), for: property, in: &style)
    } else if property == .justifyItems {
      style.justifyItems = initialJustifyItems
    } else {
      PropertyCopier.copy(property, from: .initial, to: &style)
    }
  }

  // MARK: - Lengths

  /// Lengths in `font-size` and the other font properties, which resolve
  /// against the parent's font (CSS Values 4, section 6.1.1).
  var parentLengths: LengthContext {
    let parentMetrics = metrics(of: parent.style)
    let initialMetrics = metrics(of: .initial)
    return LengthContext(
      fontSize: parent.style.fontSize,
      rootFontSize: root?.fontSize ?? ComputedStyle.initial.fontSize,
      lineHeight: Self.lineHeightPixels(parent.style, metrics: parentMetrics),
      rootLineHeight: root?.lineHeight
        ?? Self.lineHeightPixels(.initial, metrics: initialMetrics),
      viewportWidth: environment.width,
      viewportHeight: environment.height,
      metrics: parentMetrics,
      rootMetrics: root?.metrics ?? initialMetrics
    )
  }

  /// Lengths everywhere else: against the element's own font and line
  /// height, and the root element's for `rem`, `rlh`, and the other root
  /// units.
  func lengths(of style: ComputedStyle) -> LengthContext {
    let lineHeight = Self.lineHeightPixels(style, metrics: metrics)
    return LengthContext(
      fontSize: style.fontSize,
      rootFontSize: root?.fontSize ?? style.fontSize,
      lineHeight: lineHeight,
      rootLineHeight: root?.lineHeight ?? lineHeight,
      viewportWidth: environment.width,
      viewportHeight: environment.height,
      isHorizontal: style.writingMode == .horizontalTopToBottom,
      metrics: metrics,
      rootMetrics: root?.metrics ?? metrics
    )
  }

  /// The metrics of a style's first available font.
  func metrics(of style: ComputedStyle) -> FontMetrics {
    fontMetrics?.metrics(of: style) ?? .fallback
  }

  /// `line-height` as a length; `normal` is the font's (CSS Inline 3,
  /// section 5.1).
  static func lineHeightPixels(_ style: ComputedStyle, metrics: FontMetrics) -> Double {
    style.lineHeight.resolved(fontSize: style.fontSize)
      ?? style.fontSize * metrics.normalLineHeight
  }
}
