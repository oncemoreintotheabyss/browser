/// A `<media-query-list>`: Media Queries 4, section 3. It matches when any
/// of its queries does; an empty list matches everything.
public struct MediaQueryList: Sendable, Hashable {
  public var queries: [MediaQuery]

  public init(_ queries: [MediaQuery]) {
    self.queries = queries
  }

  public func matches(_ environment: MediaEnvironment) -> Bool {
    queries.isEmpty || queries.contains { $0.matches(environment) }
  }
}

/// One `<media-query>`. A query that does not match the grammar, or whose
/// result is unknown, is `not all` (section 3.2).
public struct MediaQuery: Sendable, Hashable {
  /// Whether the query starts with `not`.
  public var isNegated: Bool

  /// The media type in lowercase, or nil when the query has none, which is
  /// the same as `all`.
  public var mediaType: String?

  /// The condition, or nil when the query is only a media type.
  public var condition: MediaCondition?

  public init(isNegated: Bool = false, mediaType: String? = nil, condition: MediaCondition? = nil) {
    self.isNegated = isNegated
    self.mediaType = mediaType
    self.condition = condition
  }

  /// `not all`, what an invalid query becomes.
  public static let notAll = Self(isNegated: true, mediaType: "all")

  /// Section 2.3: `all` and `screen` match a screen; `print` and the
  /// deprecated types match nothing here; an unknown type does not match.
  /// "unknown" from the condition is false, and a query whose value is
  /// unknown is `not all`, which is false too.
  public func matches(_ environment: MediaEnvironment) -> Bool {
    let typeMatches = mediaType.map { $0 == "all" || $0 == "screen" } ?? true
    let conditionResult = condition?.evaluate(environment) ?? .true
    if conditionResult == .unknown { return false }
    let result = typeMatches && conditionResult == .true
    return isNegated ? !result : result
  }
}

/// Three-valued logic for media conditions (section 3.1, Kleene logic).
public enum MediaTruth: Sendable, Hashable {
  case `false`
  case `true`
  case unknown

  init(_ value: Bool) {
    self = value ? .true : .false
  }
}

/// `<media-condition>` and its parts.
public indirect enum MediaCondition: Sendable, Hashable {
  /// Terms joined by `and`.
  case allOf([MediaCondition])
  /// Terms joined by `or`.
  case anyOf([MediaCondition])
  case feature(MediaFeatureTest)
  /// `<general-enclosed>`: syntax this parser does not know, which is
  /// unknown.
  case generalEnclosed
  /// `not`.
  case negation(MediaCondition)

  /// Section 3.1.
  public func evaluate(_ environment: MediaEnvironment) -> MediaTruth {
    switch self {
    case .allOf(let conditions):
      let results = conditions.map { $0.evaluate(environment) }
      if results.contains(.false) { return .false }
      return results.contains(.unknown) ? .unknown : .true
    case .feature(let test):
      return test.evaluate(environment)
    case .generalEnclosed:
      return .unknown
    case .negation(let condition):
      switch condition.evaluate(environment) {
      case .false: return .true
      case .true: return .false
      case .unknown: return .unknown
      }
    case .anyOf(let conditions):
      let results = conditions.map { $0.evaluate(environment) }
      if results.contains(.true) { return .true }
      return results.contains(.unknown) ? .unknown : .false
    }
  }
}
