import Selectors

/// A declaration that applies to an element, with where it came from.
struct MatchedDeclaration {
  var priority: CascadePriority
  /// The declaration's place within its rule; a later one wins a tie.
  var position: Int
  var declaration: PropertyDeclaration
  var origin: CascadeOrigin
  /// The rule's layer rank, for `revert-layer`.
  var layerRank: Int
  /// The rule's identity, for `revert-rule`; the `style` attribute is -1.
  var rule: Int

  var isStyleAttribute: Bool { rule == -1 }
}

/// The cascade proper: from the declarations that apply to an element to
/// one cascaded value per property. CSS Cascading and Inheritance 5,
/// sections 6 and 7.3.
enum Cascade {
  /// The cascaded value of every property that has one.
  ///
  /// `property` maps each declaration's property to the one it cascades
  /// as (a flow-relative property to its physical one), or to nil to leave
  /// the declaration out. `keywords` gives the CSS-wide keyword a
  /// declaration's `var()` substitution makes, which then stands for its
  /// value.
  static func cascadedValues(
    _ matched: [MatchedDeclaration],
    keywords: SubstitutedKeywords? = nil,
    property: (PropertyID) -> PropertyID?
  ) -> [PropertyID: DeclaredValue] {
    let sorted = matched.sorted {
      $0.priority != $1.priority ? $0.priority > $1.priority : $0.position > $1.position
    }
    var winners: [PropertyID: DeclaredValue] = [:]
    var exclusions: [PropertyID: [Exclusion]] = [:]
    for var candidate in sorted {
      guard let id = property(candidate.declaration.property), winners[id] == nil else {
        continue
      }
      if let excluded = exclusions[id], excluded.contains(where: { $0.excludes(candidate) }) {
        continue
      }
      if let keyword = keywords?.keyword(of: candidate) {
        candidate.declaration.value = .cssWide(keyword)
      }
      if case .cssWide(let keyword) = candidate.declaration.value,
        let exclusion = Exclusion(rollingBack: keyword, from: candidate)
      {
        exclusions[id, default: []].append(exclusion)
        continue
      }
      winners[id] = resolvedRevert(candidate)
    }
    return winners
  }

  /// `revert` in the user-agent origin "is equivalent to unset" (section
  /// 7.3.4).
  private static func resolvedRevert(_ candidate: MatchedDeclaration) -> DeclaredValue {
    if case .cssWide(.revert) = candidate.declaration.value, candidate.origin == .userAgent {
      return .cssWide(.unset)
    }
    return candidate.declaration.value
  }

  /// What a rolling-back keyword removes from the rest of the cascade for
  /// its property.
  private enum Exclusion {
    /// `revert`: "as if no ... rules were specified" in this origin.
    case origin(CascadeOrigin)
    /// `revert-layer`: "as if no rules were specified in the current
    /// cascade layer— or between its normal and important levels", that
    /// is, every declaration of the origin from the layer's normal level up.
    case layer(origin: CascadeOrigin, level: Int, rank: Int)
    /// `revert-layer` in a `style` attribute: "it only reverts the
    /// element-attached styles".
    case styleAttribute(CascadeOrigin)
    /// `revert-rule`: "as if the current style rule had not been present".
    case rule(Int)

    init?(rollingBack keyword: CSSWideKeyword, from candidate: MatchedDeclaration) {
      switch keyword {
      case .revert:
        guard candidate.origin != .userAgent else { return nil }
        self = .origin(candidate.origin)
      case .revertLayer:
        if candidate.isStyleAttribute {
          self = .styleAttribute(candidate.origin)
        } else {
          let level = CascadePriority.level(origin: candidate.origin, isImportant: false)
          self = .layer(origin: candidate.origin, level: level, rank: candidate.layerRank)
        }
      case .revertRule:
        self = .rule(candidate.rule)
      case .inherit, .initial, .unset:
        return nil
      }
    }

    func excludes(_ candidate: MatchedDeclaration) -> Bool {
      switch self {
      case .origin(let origin):
        return candidate.origin == origin
      case .layer(let origin, let level, let rank):
        guard candidate.origin == origin else { return false }
        let priority = candidate.priority
        return priority.level > level || (priority.level == level && priority.layer >= rank)
      case .styleAttribute(let origin):
        return candidate.origin == origin && candidate.isStyleAttribute
      case .rule(let rule):
        return candidate.rule == rule
      }
    }
  }
}
