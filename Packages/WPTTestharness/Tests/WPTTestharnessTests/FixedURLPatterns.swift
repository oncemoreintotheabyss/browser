import ScriptEngineInterface

/// URL patterns whose every component's pattern string is `/fixed` and which match nothing:
/// enough to show that the page's pattern compiler reaches its realm.
struct FixedURLPatterns: URLPatternCompiling {
  func compile(
    _ input: URLPatternInput, baseURL: String?, ignoreCase: Bool
  ) throws(URLPatternFailure) -> any CompiledURLPattern {
    FixedPattern()
  }
}

/// One of `FixedURLPatterns`' patterns.
struct FixedPattern: CompiledURLPattern {
  var hasRegExpGroups: Bool { false }

  func patternString(of component: URLPatternComponent) -> String {
    "/fixed"
  }

  func match(
    _ input: URLPatternInput, baseURL: String?
  ) throws(URLPatternFailure) -> URLPatternMatch? {
    nil
  }
}
