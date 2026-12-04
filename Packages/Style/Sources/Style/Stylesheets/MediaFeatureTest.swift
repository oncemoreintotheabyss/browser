/// One `<media-feature>`: Media Queries 4, sections 2.4 and 3.
public struct MediaFeatureTest: Sendable, Hashable {
  /// The feature's name in lowercase, without a `min-` or `max-` prefix.
  public var name: String

  public var form: Form

  /// How the feature is tested.
  public enum Form: Sendable, Hashable {
    /// `(name)`: section 2.4.2.
    case boolean
    /// `(name: value)`, or a range form; `min-` is `>=` and `max-` is
    /// `<=`. Each comparison reads "feature <comparison> value".
    case comparisons([Comparison])
  }

  /// "feature `relation` value".
  public struct Comparison: Sendable, Hashable {
    public var relation: Relation
    public var value: MediaFeatureValue

    public init(relation: Relation, value: MediaFeatureValue) {
      self.relation = relation
      self.value = value
    }
  }

  public enum Relation: Sendable, Hashable {
    case equal
    case greater
    case greaterOrEqual
    case less
    case lessOrEqual

    /// The relation with its sides swapped: `value < feature` is
    /// `feature > value`.
    var flipped: Self {
      switch self {
      case .equal: .equal
      case .greater: .less
      case .greaterOrEqual: .lessOrEqual
      case .less: .greater
      case .lessOrEqual: .greaterOrEqual
      }
    }
  }

  public init(name: String, form: Form) {
    self.name = name
    self.form = form
  }

  /// Evaluates the test. An unknown feature, or a value of the wrong type
  /// for it, is unknown (section 3.2).
  public func evaluate(_ environment: MediaEnvironment) -> MediaTruth {
    guard let feature = MediaFeature(rawValue: name) else { return .unknown }
    switch form {
    case .boolean:
      return MediaTruth(feature.isTrueInBooleanContext(environment))
    case .comparisons(let comparisons):
      var all = MediaTruth.true
      for comparison in comparisons {
        let result = feature.compare(comparison, environment)
        if result == .false { return .false }
        if result == .unknown { all = .unknown }
      }
      return all
    }
  }
}

/// `<mf-value>`: `<number> | <dimension> | <ident> | <ratio>`.
public enum MediaFeatureValue: Sendable, Hashable {
  case dimension(Double, unit: String)
  /// An identifier in lowercase.
  case identifier(String)
  case number(Double)
  case ratio(Double, Double)
}
