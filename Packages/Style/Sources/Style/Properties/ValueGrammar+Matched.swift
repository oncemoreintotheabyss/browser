extension ValueGrammar {
  /// A grammar that keeps the component values `matches` consumes, when
  /// it matches: for a value with no typed form, or one that is read when
  /// it is computed.
  static func matched(
    _ matches: @escaping @Sendable (inout ValueCursor) -> Bool
  ) -> @Sendable (inout ValueCursor) -> SpecifiedValue? {
    { cursor in
      let start = cursor.position
      guard matches(&cursor) else { return nil }
      return .matched(Array(cursor.consumed(since: start)))
    }
  }
}

extension PropertyDefinition {
  /// A longhand `StyleOutput` does not carry yet, kept as written once
  /// `matches` matches it.
  static func uncarriedMatching(
    _ property: UncarriedProperty,
    _ matches: @escaping @Sendable (inout ValueCursor) -> Bool
  ) -> Self {
    uncarried(property, ValueGrammar.matched(matches))
  }
}
