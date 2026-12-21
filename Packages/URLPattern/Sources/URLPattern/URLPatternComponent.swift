import WebURL

/// One compiled component of a URL pattern.
/// https://urlpattern.spec.whatwg.org/#component
struct URLPatternComponent: Sendable, Hashable {
  /// The normalized pattern string.
  let patternString: String
  let regexp: PatternRegexpMatcher
  let groupNames: [String]
  /// Whether a group has a regular expression of the pattern's own.
  let hasRegExpGroups: Bool
  /// The part list the pattern string parsed to.
  let parts: [PatternPart]
  let options: PatternOptions
  /// The encoding callback the component was compiled with.
  let encoding: URLPatternEncoding

  /// https://urlpattern.spec.whatwg.org/#compile-a-component
  init(
    _ input: String,
    options: PatternOptions,
    encoding: URLPatternEncoding
  ) throws(URLPatternError) {
    parts = try PatternParser.parse(
      input, options: options,
      encodingCallback: { value throws(URLPatternError) in try encoding.encode(value) })
    let generated = PatternRegexpGenerator(options: options).generate(parts)
    regexp = try PatternRegexpMatcher(source: generated.source, ignoresCase: options.ignoreCase)
    groupNames = generated.groupNames
    patternString = PatternStringGenerator(options: options).generate(parts)
    hasRegExpGroups = parts.contains { $0.kind == .regexp }
    self.options = options
    self.encoding = encoding
  }

  /// Matches `input`, and makes the component's match result.
  /// https://urlpattern.spec.whatwg.org/#create-a-component-match-result
  func match(_ input: String) -> URLPattern.ComponentResult? {
    guard let values = regexp.exec(input) else { return nil }
    let groups = zip(groupNames, values).map { URLPattern.Group(name: $0, value: $1) }
    return URLPattern.ComponentResult(input: input, groups: groups)
  }

  /// Whether this protocol component matches any special scheme.
  /// https://urlpattern.spec.whatwg.org/#protocol-component-matches-a-special-scheme
  var matchesASpecialScheme: Bool {
    SpecialScheme.allCases.contains { regexp.exec($0.rawValue) != nil }
  }
}
