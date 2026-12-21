import Infra
import WebURL

/// CSP Embedded Enforcement's subsumption of a CSP list and of a policy (sections 4.2.1 and
/// 4.2.2): does a required policy allow everything the response's policies together allow?
///
/// https://w3c.github.io/webappsec-cspee/#subsumption
enum CSPSubsumption {
  /// Does `policy`, for `origin`, subsume `list`, for `listOrigin` (4.2.1)? A required policy
  /// with no directive this package knows subsumes everything, as browsers treat one.
  static func subsumes(
    _ policy: ContentSecurityPolicy?, origin: WebURL.Origin,
    list: [ContentSecurityPolicy], listOrigin: WebURL.Origin
  ) -> Bool {
    guard let policy, policy.disposition == .enforce else { return true }
    let trustedTypes = CSPTrustedTypesSubsumption(required: policy)
    let checksSources = !checkedNames(of: policy).isEmpty
    guard checksSources || trustedTypes.isRequired else { return true }
    guard !list.isEmpty, trustedTypes.isSubsumed(by: list) else { return false }
    guard checksSources else { return true }

    let effective = CSPIntersection.intersection(of: list, origin: listOrigin)
    return subsumes(policy, origin: origin, effective, origin: listOrigin)
  }

  /// Does policy `A` subsume policy `B` (4.2.2)?
  static func subsumes(
    _ policyA: ContentSecurityPolicy, origin originA: WebURL.Origin,
    _ policyB: ContentSecurityPolicy, origin originB: WebURL.Origin
  ) -> Bool {
    for name in checkedNames(of: policyA) {
      guard let valueA = CSPEffectiveDirectiveValue.value(for: name, in: policyA) else { continue }
      guard let valueB = CSPEffectiveDirectiveValue.value(for: name, in: policyB) else {
        return false
      }

      let subsumes =
        switch name {
        case "frame-ancestors":
          frameAncestorsSubsume(valueA, origin: originA, valueB, origin: originB)
        case "sandbox":
          sandboxSubsumes(valueA, valueB)
        default:
          CSPSourceListSubsumption(
            directive: name,
            listA: CSPDirective(name: name, value: valueA).sourceList, originA: originA,
            listB: CSPDirective(name: name, value: valueB).sourceList, originB: originB
          ).subsumes
        }
      if !subsumes { return false }
    }
    return true
  }

  /// The directives policy subsumption checks: those of the policy it knows, other than
  /// reporting, with `default-src` standing for each directive that falls back to it. The
  /// algorithm skips `default-src` alone, which would let a policy of only `default-src`
  /// subsume anything.
  static func checkedNames(of policy: ContentSecurityPolicy) -> [String] {
    var names: [String] = []
    for directive in policy.directives {
      let name = directive.name
      guard !["report-to", "report-uri"].contains(name),
        CSPEffectiveDirectiveValue.fallbackList(name) != nil
      else { continue }

      let expanded = name == "default-src" ? fallingBackToDefault : [name]
      names += expanded.filter { !names.contains($0) }
    }
    return names
  }

  private static let fallingBackToDefault = [
    "child-src", "connect-src", "font-src", "frame-src", "img-src", "manifest-src", "media-src",
    "object-src", "script-src", "style-src", "worker-src",
  ]

  private static func frameAncestorsSubsume(
    _ valueA: [String], origin originA: WebURL.Origin,
    _ valueB: [String], origin originB: WebURL.Origin
  ) -> Bool {
    let listA = CSPDirective(name: "frame-ancestors", value: valueA).sourceList
    let listB = CSPDirective(name: "frame-ancestors", value: valueB).sourceList
    let none: [CSPSourceExpression] = [.keyword(.none)]
    if listB == none { return true }
    if listA == none { return false }
    return listB.allSatisfy { expressionB in
      listA.contains { expressionA in
        CSPExpressionSubsumption.subsumes(
          expressionA, origin: originA, expressionB, origin: originB)
      }
    }
  }

  /// `A` subsumes `B` when `B` is at least as sandboxed: it allows nothing `A` does not.
  private static func sandboxSubsumes(_ valueA: [String], _ valueB: [String]) -> Bool {
    let allowedA = Set(valueA.map { $0.asciiLowercased() })
    return valueB.allSatisfy { allowedA.contains($0.asciiLowercased()) }
  }
}
