import Infra

/// Subsumption of the Trusted Types directives, `require-trusted-types-for` and
/// `trusted-types`, which CSP Embedded Enforcement does not define. This follows the tentative
/// web-platform-tests (`subsumption_algorithm-trusted_types.tentative.html`): a required
/// `require-trusted-types-for 'script'` needs an enforced returned policy that has it, and a
/// required `trusted-types` needs the returned policies' `trusted-types` together to allow
/// exactly what it allows.
struct CSPTrustedTypesSubsumption {
  /// What a `trusted-types` directive allows: policy names (case-sensitive), every name (`*`),
  /// and whether a name may be used twice (`'allow-duplicates'`).
  struct Allowance: Equatable {
    var allowsAnyName = false
    var names: Set<String> = []
    var allowsDuplicates = false

    init(_ value: [String]) {
      for token in value {
        switch token.asciiLowercased() {
        case "*": allowsAnyName = true
        case "'allow-duplicates'": allowsDuplicates = true
        case "'none'": continue
        default: names.insert(token)
        }
      }
      normalize()
    }

    /// Allows a name only when both do.
    func intersection(_ other: Allowance) -> Allowance {
      var result = self
      result.allowsAnyName = allowsAnyName && other.allowsAnyName
      result.names =
        allowsAnyName ? other.names : other.allowsAnyName ? names : names.intersection(other.names)
      result.allowsDuplicates = allowsDuplicates && other.allowsDuplicates
      result.normalize()
      return result
    }

    /// Names do not matter when any is allowed, nor duplicates when none is.
    private mutating func normalize() {
      if allowsAnyName { names = [] }
      if !allowsAnyName && names.isEmpty { allowsDuplicates = false }
    }
  }

  var required: ContentSecurityPolicy

  /// Whether the required policy has a Trusted Types directive to check.
  var isRequired: Bool {
    required.contains("require-trusted-types-for") || required.contains("trusted-types")
  }

  func isSubsumed(by list: [ContentSecurityPolicy]) -> Bool {
    let enforced = list.filter { $0.disposition == .enforce }
    if let directive = required.directive(named: "require-trusted-types-for"),
      Self.requiresForScript(directive.value),
      !enforced.contains(where: { policy in
        policy.directive(named: "require-trusted-types-for").map {
          Self.requiresForScript($0.value)
        }
          ?? false
      })
    {
      return false
    }
    guard let directive = required.directive(named: "trusted-types") else { return true }

    let returned = enforced.compactMap { $0.directive(named: "trusted-types") }
    guard let first = returned.first else { return false }

    let allowed = returned.dropFirst().reduce(Allowance(first.value)) { allowance, directive in
      allowance.intersection(Allowance(directive.value))
    }
    return allowed == Allowance(directive.value)
  }

  private static func requiresForScript(_ value: [String]) -> Bool {
    value.contains { $0.asciiLowercased() == "'script'" }
  }
}
