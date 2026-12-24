import Infra
import Selectors

/// The style rules that apply to a document, ready to match: every rule
/// whose media conditions hold, with its place in the cascade, and each of
/// its selectors filed under its `bucketKey`.
///
/// Built once per set of stylesheets and media environment; matching an
/// element looks only in the buckets of its ID, classes, and local name,
/// and the catch-all. The `Selectors` benchmark measured matching every
/// rule against every element at five times the cost of bucketing.
public struct RuleSet: Sendable {
  /// A style rule with where it sits in the cascade.
  struct Rule: Sendable {
    var declarations: [CascadeDeclaration]
    var origin: CascadeOrigin
    /// The rule's layer in its origin's layer order, from 0; unlayered
    /// rules are at `layerCount`.
    var layer: Int
    var layerCount: Int
    /// Order of appearance across all stylesheets.
    var order: Int
    /// The `@scope` rules the rule sits in, outermost first.
    var scopes: [ScopeRange] = []
  }

  /// One complex selector of a rule.
  struct Entry: Sendable {
    var selector: ComplexSelector
    var specificity: SelectorSpecificity
    var rule: Int
    /// The pseudo-element the selector styles, if any; only `::before`,
    /// `::after`, and `::marker` are kept.
    var pseudoElement: PseudoElement?
    /// What the subject's ancestors must have, for the `AncestorFilter`.
    var ancestorHashes: [UInt32]
  }

  private(set) var rules: [Rule] = []
  private(set) var byID: [String: [Entry]] = [:]
  private(set) var byClass: [String: [Entry]] = [:]
  private(set) var byLocalName: [String: [Entry]] = [:]
  private(set) var universal: [Entry] = []
  /// How many cascade layers the author origin has, which places the
  /// `style` attribute above them.
  private(set) var authorLayerCount = 0
  /// The host states the filed selectors mention, anywhere in them.
  private(set) var usedStates: Set<ElementState> = []

  /// Whether any rule's selector depends on `state` (`:hover`, `:focus`,
  /// `:target`): when none does, a change to it cannot change a style, and
  /// an embedder need not style the document again.
  public func usesState(_ state: ElementState) -> Bool {
    usedStates.contains(state)
  }

  /// Whether any rule calls `sibling-index()` or `sibling-count()`, in a
  /// value or a custom property: then elements with the same parent and
  /// rules may differ, and each needs its place among its siblings.
  private(set) var usesTreeCounting = false

  static func usesTreeCounting(_ declaration: PropertyDeclaration) -> Bool {
    switch declaration.value {
    case .unparsed(let unparsed): TreeCounting.isUsed(in: unparsed.values)
    case .specified(.tokens(let tokens)): TreeCounting.isUsed(in: tokens)
    default: false
    }
  }

  /// The number of selectors filed, each once however many buckets hold it.
  public private(set) var selectorCount = 0

  /// The rules of `stylesheets`, in the order given, that apply in
  /// `environment`. Within an origin, earlier stylesheets come first in
  /// order of appearance.
  public init(stylesheets: [Stylesheet], environment: MediaEnvironment) {
    for origin in [CascadeOrigin.userAgent, .user, .author] {
      let sheets = stylesheets.enumerated().filter { $0.element.origin == origin }
      add(sheets.map { (index: $0.offset, sheet: $0.element) }, origin: origin, environment)
    }
  }

  /// An `@keyframes` rule takes no part in matching, but its layer takes
  /// its place in the layer order all the same.
  private static func registerLayer(
    of rule: KeyframesRule,
    stylesheet index: Int,
    in layers: LayerOrder,
    _ environment: MediaEnvironment
  ) {
    guard rule.conditions.allSatisfy({ $0.matches(environment) }), let layer = rule.layer
    else { return }
    layers.register(key(layer, stylesheet: index))
  }

  private mutating func add(
    _ sheets: [(index: Int, sheet: Stylesheet)],
    origin: CascadeOrigin,
    _ environment: MediaEnvironment
  ) {
    let layers = LayerOrder()
    var applicable: [(rule: StyleRule, layer: [LayerOrder.Key]?)] = []
    for (index, sheet) in sheets {
      for item in sheet.items {
        switch item {
        case .layer(let name, let conditions):
          guard conditions.allSatisfy({ $0.matches(environment) }) else { continue }
          layers.register(Self.key(name, stylesheet: index))
        case .styleRule(let rule):
          guard rule.conditions.allSatisfy({ $0.matches(environment) }) else { continue }
          let layer = rule.layer.map { Self.key($0, stylesheet: index) }
          if let layer { layers.register(layer) }
          applicable.append((rule, layer))
        case .keyframes(let rule):
          Self.registerLayer(of: rule, stylesheet: index, in: layers, environment)
        }
      }
    }
    let (ranks, count) = layers.ranks()
    if origin == .author { authorLayerCount = count }
    for (rule, layer) in applicable {
      let ruleIndex = rules.count
      rules.append(
        Rule(
          declarations: rule.declarations,
          origin: origin,
          layer: layer.flatMap { ranks[$0] } ?? count,
          layerCount: count,
          order: ruleIndex,
          scopes: rule.scopes
        ))
      for scope in rule.scopes {
        usedStates.formUnion(Self.elementStates(of: scope))
      }
      if !usesTreeCounting {
        usesTreeCounting = rule.declarations.contains { Self.usesTreeCounting($0.declaration) }
      }
      for selector in rule.selectors.selectors {
        file(selector, rule: ruleIndex)
      }
    }
  }

  /// The host states a scope's roots and limits depend on.
  private static func elementStates(of scope: ScopeRange) -> Set<ElementState> {
    let selectors = (scope.start?.selectors ?? []) + (scope.end?.selectors ?? [])
    return selectors.reduce(into: []) { $0.formUnion($1.elementStates) }
  }

  private static func key(_ name: LayerName, stylesheet: Int) -> [LayerOrder.Key] {
    name.segments.map { segment in
      switch segment {
      case .anonymous(let number): .anonymous(stylesheet: stylesheet, number: number)
      case .named(let name): .named(name)
      }
    }
  }

  /// Files a selector under its bucket key: its ID, else its first class,
  /// else its local name, else the catch-all. Keys are ASCII lowercase, so
  /// that one bucket serves both case-sensitive and case-insensitive
  /// matching; the matcher still decides.
  private mutating func file(_ selector: ComplexSelector, rule: Int) {
    var pseudoElement: PseudoElement?
    if let selected = selector.pseudoElement?.pseudoElement {
      guard selected == .before || selected == .after || selected == .marker else { return }
      pseudoElement = selected
    }
    usedStates.formUnion(selector.elementStates)
    selectorCount += 1
    let entry = Entry(
      selector: selector,
      specificity: selector.specificity,
      rule: rule,
      pseudoElement: pseudoElement,
      ancestorHashes: AncestorFilter.ancestorHashes(of: selector)
    )
    let key = selector.bucketKey
    if let id = key.id {
      byID[id.asciiLowercased(), default: []].append(entry)
    } else if let name = key.classes.first {
      byClass[name.asciiLowercased(), default: []].append(entry)
    } else if let name = key.localName {
      byLocalName[name.asciiLowercaseName, default: []].append(entry)
    } else if let names = HeadingBuckets.localNames(of: selector) {
      for name in names {
        byLocalName[name, default: []].append(entry)
      }
    } else {
      universal.append(entry)
    }
  }
}
