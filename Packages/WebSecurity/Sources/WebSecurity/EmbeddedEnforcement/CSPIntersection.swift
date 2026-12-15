import WebURL

/// CSP Embedded Enforcement's intersection (section 4.1): the net effect of a CSP list as one
/// policy, which subsumption compares a required policy with.
///
/// https://w3c.github.io/webappsec-cspee/#intersection
enum CSPIntersection {
  /// The intersection of the list's enforced policies for `origin` (4.1.1).
  static func intersection(of list: [ContentSecurityPolicy], origin: WebURL.Origin)
    -> ContentSecurityPolicy
  {
    var result = ContentSecurityPolicy(directives: [], disposition: .enforce, source: .header)
    for policy in list where policy.disposition == .enforce {
      result = intersection(result, policy, origin: origin)
    }
    return result
  }

  /// The intersection of two enforced policies for `origin` (4.1.2).
  static func intersection(
    _ policyA: ContentSecurityPolicy, _ policyB: ContentSecurityPolicy, origin: WebURL.Origin
  ) -> ContentSecurityPolicy {
    if policyA.directives.isEmpty { return policyB }
    if policyB.directives.isEmpty { return policyA }

    var names: [String] = []
    for directive in policyA.directives + policyB.directives where !names.contains(directive.name) {
      names.append(directive.name)
    }
    var directives: [CSPDirective] = []
    for name in names where name != "report-uri" && name != "report-to" {
      let valueA = CSPEffectiveDirectiveValue.value(for: name, in: policyA)
      let valueB = CSPEffectiveDirectiveValue.value(for: name, in: policyB)
      guard valueA != nil || valueB != nil, CSPEffectiveDirectiveValue.isSourceList(name) else {
        continue
      }
      guard let valueA else {
        directives.append(CSPDirective(name: name, value: valueB ?? []))
        continue
      }
      guard let valueB else {
        directives.append(CSPDirective(name: name, value: valueA))
        continue
      }
      let value = sourceListIntersection(
        CSPDirective(name: name, value: valueA).sourceList,
        CSPDirective(name: name, value: valueB).sourceList,
        directive: name, origin: origin)
      directives.append(CSPDirective(name: name, value: value.map(\.serialized)))
    }
    return ContentSecurityPolicy(directives: directives, disposition: .enforce, source: .header)
  }

  /// The intersection of two source lists of the directive `directive` for `origin` (4.1.3).
  static func sourceListIntersection(
    _ listA: [CSPSourceExpression], _ listB: [CSPSourceExpression],
    directive: String, origin: WebURL.Origin
  ) -> [CSPSourceExpression] {
    let effectiveA = effectiveSourceList(listA, directive: directive, origin: origin)
    let effectiveB = effectiveSourceList(listB, directive: directive, origin: origin)
    let none: [CSPSourceExpression] = [.keyword(.none)]
    if effectiveA == none || effectiveB == none { return none }

    let schemes = effectiveB.filter { expression in
      if case .scheme = expression { return effectiveA.contains(expression) }
      return false
    }
    var intersection: [CSPSourceExpression] = []
    func append(_ expression: CSPSourceExpression) {
      if !intersection.contains(expression) { intersection.append(expression) }
    }
    for expression in schemes {
      if expression == .scheme("https"), schemes.contains(.scheme("http")) { continue }
      if expression == .scheme("wss"), schemes.contains(.scheme("ws")) { continue }
      append(expression)
    }
    for expressionA in effectiveA {
      if case .scheme = expressionA, schemes.contains(expressionA) { continue }
      for expressionB in effectiveB {
        if let common = common(expressionA, expressionB, schemes: schemes, origin: origin) {
          append(common)
        }
      }
    }
    // "If no such source list exists ... the intersection will be « 'none' »."
    return intersection.isEmpty ? none : intersection
  }

  /// Step 10.2's inner loop: what one expression of each list have in common, if anything.
  private static func common(
    _ expressionA: CSPSourceExpression, _ expressionB: CSPSourceExpression,
    schemes: [CSPSourceExpression], origin: WebURL.Origin
  ) -> CSPSourceExpression? {
    guard expressionA.isSchemeOrHost, expressionB.isSchemeOrHost else {
      switch expressionA {
      case .keyword, .nonce, .hash: return expressionA == expressionB ? expressionA : nil
      default: return nil
      }
    }
    if let schemeB = CSPPartMatching.scheme(of: expressionB, origin: origin),
      schemes.contains(.scheme(schemeB))
    {
      return nil
    }
    return CSPExpressionIntersection.intersection(expressionA, expressionB, origin: origin)
  }

  /// The effective source list (4.1.4.2): `'self'` and `*` expanded, insecure schemes given
  /// their secure variants, and ineffective tokens removed.
  static func effectiveSourceList(
    _ list: [CSPSourceExpression], directive: String, origin: WebURL.Origin
  ) -> [CSPSourceExpression] {
    let none: [CSPSourceExpression] = [.keyword(.none)]
    if list.isEmpty || list == none { return none }

    var result: [CSPSourceExpression] = []
    for expression in list where isEffective(expression, in: list, directive: directive) {
      switch expression {
      case .keyword(.self):
        result += rewritingSelf(origin)
      case .wildcard:
        result += CSPSourceListSubsumption.wildcardSchemes(origin: origin)
      default:
        result += secureVariants(of: expression)
        result.append(expression)
      }
    }
    if result.isEmpty || result == [.keyword(.strictDynamic)] { return none }
    return result
  }

  /// Step 3's conditions for an expression to have an effect. Two depart from the algorithm,
  /// as CSP's matching and upstream's tests do: `'strict-dynamic'` also makes `'self'`
  /// ineffective in `script-src`, and a nonce or hash makes `'unsafe-inline'` ineffective in
  /// `style-src` too.
  static func isEffective(
    _ expression: CSPSourceExpression, in list: [CSPSourceExpression], directive: String
  ) -> Bool {
    let isScriptOrStyle = directive == "script-src" || directive == "style-src"
    let strictDynamic = directive == "script-src" && list.contains(.keyword(.strictDynamic))
    switch expression {
    case .keyword(.self):
      return !strictDynamic
    case .keyword(.none):
      return false
    case .keyword(.strictDynamic):
      return directive == "script-src"
    case .keyword(.unsafeInline) where isScriptOrStyle:
      return !strictDynamic && !list.contains { $0.isNonceOrHash }
    case .keyword, .nonce, .hash:
      return isScriptOrStyle
    case .scheme, .host, .wildcard:
      return !strictDynamic
    }
  }

  private static func secureVariants(of expression: CSPSourceExpression) -> [CSPSourceExpression] {
    switch expression {
    case .scheme("http"): return [.scheme("https")]
    case .scheme("ws"): return [.scheme("wss")]
    case .host(var source) where source.scheme == "http" || source.scheme == "ws":
      source.scheme = source.scheme == "http" ? "https" : "wss"
      return [.host(source)]
    default:
      return []
    }
  }

  /// Rewrites `'self'` as a `host-source` for `origin`: none for an opaque origin (4.3.3).
  static func rewritingSelf(_ origin: WebURL.Origin) -> [CSPSourceExpression] {
    guard case .tuple = origin, let expression = CSPSourceExpression(parsing: origin.serialized)
    else { return [] }

    return [expression]
  }
}

extension CSPSourceExpression {
  var isNonceOrHash: Bool {
    switch self {
    case .nonce, .hash: true
    default: false
    }
  }
}
