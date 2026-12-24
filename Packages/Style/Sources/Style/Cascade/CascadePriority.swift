import Selectors

/// Where a declaration sits in the cascade: CSS Cascading and Inheritance
/// 5, section 6.1, with scope proximity from level 6. Comparing two
/// priorities compares the criteria in the section's order: origin and
/// importance, element-attached styles, layers, specificity, scope
/// proximity, order of appearance. A greater priority wins.
struct CascadePriority: Comparable {
  /// Origin and importance, from normal user-agent declarations (0) to
  /// important user-agent declarations (5). Transitions and animations are
  /// not supported.
  var level: Int

  /// Element-attached styles and layers in one number: the layer's place
  /// for normal declarations, reversed for important ones ("for important
  /// rules the declaration whose cascade layer is earliest wins"), with
  /// unlayered declarations after every layer for normal and before every
  /// layer for important, and a `style` attribute above all of them in
  /// both ("declarations that are attached directly to an element ... take
  /// precedence over declarations the same importance that are mapped via
  /// style rule").
  var layer: Int

  var specificity: SelectorSpecificity

  /// Scope proximity (CSS Cascading and Inheritance 6, section 6.1): the
  /// generations between the element and the scoping root, fewer winning,
  /// with `Int.max` for declarations outside `@scope`.
  var scopeProximity = Int.max

  /// Order of appearance; a `style` attribute comes after every stylesheet.
  var order: Int

  /// Section 6.1's list of origins, from lowest to highest.
  static func level(origin: CascadeOrigin, isImportant: Bool) -> Int {
    switch (origin, isImportant) {
    case (.userAgent, false): 0
    case (.user, false): 1
    case (.author, false): 2
    case (.author, true): 3
    case (.user, true): 4
    case (.userAgent, true): 5
    }
  }

  /// The `layer` value of a rule in layer `rank` of `count` layers, where
  /// `count` means unlayered.
  static func layer(rank: Int, count: Int, isImportant: Bool) -> Int {
    isImportant ? count - rank : rank
  }

  /// The `layer` value of a `style` attribute in an origin with `count`
  /// layers.
  static func styleAttributeLayer(count: Int) -> Int {
    count + 1
  }

  static func < (lhs: Self, rhs: Self) -> Bool {
    if lhs.level != rhs.level { return lhs.level < rhs.level }
    if lhs.layer != rhs.layer { return lhs.layer < rhs.layer }
    if lhs.specificity != rhs.specificity { return lhs.specificity < rhs.specificity }
    if lhs.scopeProximity != rhs.scopeProximity {
      return lhs.scopeProximity > rhs.scopeProximity
    }
    return lhs.order < rhs.order
  }
}
