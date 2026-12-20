/// The URL Pattern Standard's patterns, as a realm's `URLPattern` class needs them: one is
/// made from what the constructor is given, and then matches what `test()` and `exec()` are
/// given.
///
/// The page supplies them, so that neither this seam nor a script engine depends on a URL
/// pattern implementation.
///
/// https://urlpattern.spec.whatwg.org/#urlpattern-class
public protocol URLPatternCompiling {
  /// "Create a URL pattern" from `input`, relative to `baseURL` when given, matching case
  /// insensitively when `ignoreCase`. Throws for an invalid pattern, and for components given
  /// with a `baseURL`: the constructor throws a `TypeError` then.
  ///
  /// https://urlpattern.spec.whatwg.org/#url-pattern-create
  func compile(
    _ input: URLPatternInput, baseURL: String?, ignoreCase: Bool
  ) throws(URLPatternFailure) -> any CompiledURLPattern
}

/// One URL pattern, kept by the `URLPattern` object made with it.
///
/// https://urlpattern.spec.whatwg.org/#url-pattern
public protocol CompiledURLPattern {
  /// Whether a component's pattern has a regular expression group.
  ///
  /// https://urlpattern.spec.whatwg.org/#url-pattern-has-regexp-groups
  var hasRegExpGroups: Bool { get }

  /// The normalized pattern string of `component`, as its getter returns it.
  ///
  /// https://urlpattern.spec.whatwg.org/#dom-urlpattern-protocol
  func patternString(of component: URLPatternComponent) -> String

  /// "Match" `input`, relative to `baseURL` when given: the result, or nil when it does not
  /// match or `input` is not a URL. Throws for components given with a `baseURL`, as the
  /// constructor does.
  ///
  /// https://urlpattern.spec.whatwg.org/#url-pattern-match
  func match(
    _ input: URLPatternInput, baseURL: String?
  ) throws(URLPatternFailure) -> URLPatternMatch?
}
