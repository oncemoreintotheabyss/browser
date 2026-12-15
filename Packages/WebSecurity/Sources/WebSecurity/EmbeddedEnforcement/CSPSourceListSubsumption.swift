import WebURL

/// CSP Embedded Enforcement's source list subsumption (section 4.2.3): does source list `A`
/// of a directive allow everything source list `B` of the same directive allows?
///
/// https://w3c.github.io/webappsec-cspee/#subsume-source-list
struct CSPSourceListSubsumption {
  var directive: String
  var listA: [CSPSourceExpression]
  var originA: WebURL.Origin
  var listB: [CSPSourceExpression]
  var originB: WebURL.Origin

  /// An empty list allows nothing, as `'none'` does: the algorithm's steps 2 and 3 read it as
  /// allowing everything, which upstream's tests and CSP's own matching contradict.
  var subsumes: Bool {
    let none: [CSPSourceExpression] = [.keyword(.none)]
    if listB.isEmpty || listB == none { return true }
    if listA.isEmpty || listA == none { return false }
    guard keywordsSubsume else { return false }

    let expressionsA = Self.expanded(listA, origin: originA, directive: directive)
    let expressionsB = Self.expanded(listB, origin: originB, directive: directive)
    if expressionsB.isEmpty { return true }
    if expressionsA.isEmpty { return false }

    let honorsNoncesAndHashes = ["script-src", "style-src"].contains(directive)
    return expressionsB.allSatisfy { expressionB in
      switch expressionB {
      case .nonce where !honorsNoncesAndHashes, .hash where !honorsNoncesAndHashes:
        return true
      default:
        return expressionsA.contains { expressionA in
          CSPExpressionSubsumption.subsumes(
            expressionA, origin: originA, expressionB, origin: originB)
        }
      }
    }
  }

  /// Steps 4 and 5: what `B` allows by keyword, `A` must allow too.
  private var keywordsSubsume: Bool {
    if directive == "script-src", listB.contains(.keyword(.strictDynamic)),
      !listA.contains(.keyword(.strictDynamic))
    {
      return false
    }
    guard directive == "script-src" || directive == "style-src" else { return true }

    for keyword in [CSPKeyword.unsafeEval, .unsafeHashes]
    where listB.contains(.keyword(keyword)) && !listA.contains(.keyword(keyword)) {
      return false
    }
    let type: CSPInlineType = directive == "script-src" ? .script : .style
    return !CSPElementMatching.allowsAllInline(listB, type)
      || CSPElementMatching.allowsAllInline(listA, type)
  }

  /// Steps 7 and 8: `'self'` becomes the origin, `*` the schemes it allows, and the other
  /// keywords go, as do the expressions that have no effect in the list (`'strict-dynamic'`
  /// makes `'self'`, `*`, and scheme and host sources ineffective in `script-src`).
  static func expanded(
    _ list: [CSPSourceExpression], origin: WebURL.Origin, directive: String
  ) -> [CSPSourceExpression] {
    var expressions: [CSPSourceExpression] = []
    for expression in list
    where CSPIntersection.isEffective(expression, in: list, directive: directive) {
      switch expression {
      case .keyword(.self):
        expressions += CSPIntersection.rewritingSelf(origin)
      case .wildcard:
        expressions += wildcardSchemes(origin: origin)
      case .keyword:
        continue
      default:
        expressions.append(expression)
      }
    }
    return expressions
  }

  /// The schemes `*` allows. Not `data:` and `blob:` for `img-src` and `media-src`, which the
  /// algorithm adds: CSP's `*` matches neither, and upstream's tests expect `*` not to subsume
  /// them.
  static func wildcardSchemes(origin: WebURL.Origin) -> [CSPSourceExpression] {
    var schemes = ["ftp", "http", "https", "ws", "wss"]
    if let scheme = CSPPartMatching.originScheme(origin) { schemes.append(scheme) }
    return schemes.map(CSPSourceExpression.scheme)
  }
}
