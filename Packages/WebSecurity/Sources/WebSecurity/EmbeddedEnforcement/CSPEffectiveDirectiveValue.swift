/// CSP Embedded Enforcement's effective directive value (section 4.1.4.1): the value of a
/// directive, or of the one it falls back to, in a policy.
///
/// https://w3c.github.io/webappsec-cspee/#effective-directive
enum CSPEffectiveDirectiveValue {
  /// The directives `name` falls back to, itself first, or nil for a directive this does not
  /// know. `plugin-types` is not known: CSP Level 3 removed it.
  static func fallbackList(_ name: String) -> [String]? {
    let fetchList = CSPEffectiveDirective.fallbackList(name)
    if !fetchList.isEmpty { return fetchList }
    switch name {
    case "child-src", "script-src", "style-src":
      return [name, "default-src"]
    case "base-uri", "block-all-mixed-content", "default-src", "form-action", "frame-ancestors",
      "report-uri", "require-sri-for", "sandbox", "upgrade-insecure-requests":
      return [name]
    default:
      return nil
    }
  }

  /// The value of the first directive of `name`'s fallback list that `policy` has.
  static func value(for name: String, in policy: ContentSecurityPolicy) -> [String]? {
    for fallback in fallbackList(name) ?? [] {
      if let directive = policy.directive(named: fallback) { return directive.value }
    }
    return nil
  }

  /// Whether the directive's value is a source list.
  static func isSourceList(_ name: String) -> Bool {
    switch name {
    case "block-all-mixed-content", "report-uri", "require-sri-for", "sandbox",
      "upgrade-insecure-requests":
      false
    default:
      fallbackList(name) != nil
    }
  }
}
