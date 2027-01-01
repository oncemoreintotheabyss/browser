import CSSParser
import StyleOutput

extension StyleComputer {
  /// The element's custom properties: inherited from the parent, then set
  /// by its own declarations, then with `var()` resolved (CSS Variables 1,
  /// sections 2 and 3). The initial value of each is the guaranteed-invalid
  /// value, which is the property being absent.
  func computeCustomProperties(_ cascaded: [PropertyID: DeclaredValue])
    -> [String: [CSSComponentValue]]
  {
    var properties = parent.customProperties
    var isChanged = false
    for (id, value) in cascaded {
      guard case .custom(let name) = id else { continue }
      isChanged = true
      switch value {
      case .specified(.tokens(let tokens)): properties[name] = tokens
      case .cssWide(.initial): properties[name] = nil
      case .cssWide: properties[name] = parent.customProperties[name]
      default: break
      }
    }
    return isChanged ? VariableSubstitution.resolveCustomProperties(properties) : properties
  }

  /// What a value parsed again at computed-value time knows of the
  /// element.
  struct ElementContext {
    /// What `currentcolor` inside a color function stands for.
    var currentColor: AbsoluteColor
    /// The used color scheme, for `light-dark()` and the system colors.
    var colorScheme: ColorScheme
    /// The system colors the page sets for its links.
    var linkColors: LinkColors
    /// The relative lengths of math functions that must resolve to a
    /// number.
    var lengths: LengthContext
    /// The element's place among its siblings, for `sibling-index()` and
    /// `sibling-count()`; nil when the document's rules use neither.
    var treeCounting: TreeCounting?
  }

  /// A declared value with `var()` substituted and parsed again for its
  /// longhand, knowing `element`. A value that fails is "invalid at
  /// computed-value time", which behaves as `unset` (CSS Variables 1,
  /// section 3).
  func substituted(
    _ value: DeclaredValue, _ customProperties: [String: [CSSComponentValue]],
    element: ElementContext? = nil
  ) -> DeclaredValue {
    guard case .unparsed(let unparsed) = value else { return value }
    guard
      let substituted = VariableSubstitution.substitute(
        unparsed.values, lookup: { customProperties[$0] }),
      let definition = PropertyRegistry.definition(named: unparsed.declaredName),
      let index = definition.longhands.firstIndex(of: unparsed.longhand)
    else { return .cssWide(.unset) }
    if let keyword = CSSWideKeyword(substituted) {
      return .cssWide(keyword)
    }
    let reparsed = ColorParser.$currentColor.withValue(element?.currentColor) {
      ColorParser.$colorScheme.withValue(element?.colorScheme) {
        ColorParser.$linkColors.withValue(element?.linkColors ?? LinkColors()) {
          CalculationEvaluator.$relativeLengths.withValue(element?.lengths) {
            TreeCounting.$current.withValue(element?.treeCounting) {
              DeclarationParser.parseValue(substituted, as: definition)
            }
          }
        }
      }
    }
    guard let parsed = reparsed else {
      return .cssWide(.unset)
    }
    return parsed[index]
  }
}
