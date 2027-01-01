import DOM
import Infra
import Selectors

extension RuleSet {
  /// The selectors that match an element, or one of its pseudo-elements.
  struct Matches: Hashable {
    /// For each matching selector, its rule and specificity: everything
    /// about the match the cascade reads.
    var entries: [MatchedRule]
  }

  struct MatchedRule: Hashable {
    var rule: Int
    var specificity: SelectorSpecificity
    /// The generations between the element and its scoping root, or
    /// `Int.max` for a rule outside `@scope`.
    var scopeProximity = Int.max
  }

  /// The rules whose selectors match `element`, or its `pseudoElement`,
  /// looking only in the buckets the element can be in, and skipping the
  /// selectors whose ancestors `filter` rules out.
  func matches(
    _ element: NodeID,
    pseudoElement: PseudoElement?,
    matcher: SelectorMatcher<DOMSelectorTree>,
    filter: AncestorFilter
  ) -> Matches {
    let tree = matcher.tree.tree
    var entries: [MatchedRule] = []
    func consider(_ bucket: [Entry]?) {
      for entry in bucket ?? [] where entry.pseudoElement == pseudoElement {
        guard filter.mayContainAll(entry.ancestorHashes) else { continue }
        let scopes = rules[entry.rule].scopes
        if !scopes.isEmpty {
          let proximity = Self.scopeProximity(
            of: entry.selector, element, isOriginating: pseudoElement != nil,
            scopes: scopes[...], matcher: matcher)
          if let proximity {
            entries.append(
              MatchedRule(
                rule: entry.rule, specificity: entry.specificity, scopeProximity: proximity))
          }
          continue
        }
        let isMatch =
          pseudoElement == nil
          ? matcher.matches(entry.selector, element)
          : matcher.matchesOriginatingElement(entry.selector, element)
        if isMatch {
          entries.append(MatchedRule(rule: entry.rule, specificity: entry.specificity))
        }
      }
    }
    if let id = tree.id(of: element) {
      consider(byID[id.asciiLowercased()])
    }
    if let classes = tree.attribute(localName: "class", namespace: nil, of: element) {
      let names = Self.classNames(classes)
      for (index, name) in names.enumerated() where !names[..<index].contains(name) {
        consider(byClass[name])
      }
    }
    if let name = tree.localName(of: element) {
      consider(byLocalName[name.lowercased()])
    }
    consider(universal)
    return Matches(entries: entries)
  }

  /// The class names of a `class` attribute in ASCII lowercase: the
  /// attribute split on ASCII white space (DOM, section 4.9, "classes").
  /// Split on the UTF-8 bytes, since ASCII white space is never part of
  /// another character.
  static func classNames(_ value: String) -> [String] {
    value.utf8.split(whereSeparator: \.isASCIIWhitespaceByte).map {
      String(Substring($0)).asciiLowercased()
    }
  }

  /// Every declaration of the matched rules, with its cascade priority.
  func declarations(of matches: Matches) -> [MatchedDeclaration] {
    var result: [MatchedDeclaration] = []
    for match in matches.entries {
      let rule = rules[match.rule]
      for (position, declaration) in rule.declarations.enumerated() {
        let priority = CascadePriority(
          level: CascadePriority.level(origin: rule.origin, isImportant: declaration.isImportant),
          layer: CascadePriority.layer(
            rank: rule.layer, count: rule.layerCount, isImportant: declaration.isImportant),
          specificity: match.specificity,
          scopeProximity: match.scopeProximity,
          order: rule.order
        )
        result.append(
          MatchedDeclaration(
            priority: priority,
            position: position,
            declaration: declaration.declaration,
            origin: rule.origin,
            layerRank: rule.layer,
            rule: match.rule
          ))
      }
    }
    return result
  }

  /// The declarations of presentational hints: in the user-agent origin
  /// (see the origins decision), after every user-agent rule.
  func presentationalHintDeclarations(_ declarations: [CascadeDeclaration])
    -> [MatchedDeclaration]
  {
    userAgentDeclarations(declarations, layer: Int(Int32.max), order: rules.count, rule: -2)
  }

  /// Declarations in the user-agent origin before every user-agent rule, for
  /// defaults no selector can say.
  func defaultDeclarations(_ declarations: [CascadeDeclaration]) -> [MatchedDeclaration] {
    userAgentDeclarations(declarations, layer: -1, order: -1, rule: -3)
  }

  private func userAgentDeclarations(
    _ declarations: [CascadeDeclaration], layer: Int, order: Int, rule: Int
  ) -> [MatchedDeclaration] {
    declarations.enumerated().map { position, declaration in
      MatchedDeclaration(
        priority: CascadePriority(
          level: CascadePriority.level(origin: .userAgent, isImportant: false),
          layer: layer,
          specificity: .zero,
          order: order
        ),
        position: position,
        declaration: declaration.declaration,
        origin: .userAgent,
        layerRank: layer,
        rule: rule
      )
    }
  }

  /// The declarations of a `style` attribute, which are author-origin,
  /// element-attached, and after every stylesheet (section 6.1).
  func styleAttributeDeclarations(_ declarations: [CascadeDeclaration]) -> [MatchedDeclaration] {
    let count = authorLayerCount
    return declarations.enumerated().map { position, declaration in
      MatchedDeclaration(
        priority: CascadePriority(
          level: CascadePriority.level(origin: .author, isImportant: declaration.isImportant),
          layer: CascadePriority.styleAttributeLayer(count: count),
          specificity: .zero,
          order: rules.count
        ),
        position: position,
        declaration: declaration.declaration,
        origin: .author,
        layerRank: count + 1,
        rule: -1
      )
    }
  }
}
