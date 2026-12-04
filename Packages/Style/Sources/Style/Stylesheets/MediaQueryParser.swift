import CSSParser

/// Parses `<media-query-list>`: Media Queries 4, section 3.
///
/// "To parse a <media-query-list> production, parse a comma-separated list
/// of component values, then parse each entry in the returned list as a
/// <media-query>." A query that does not match is `not all` (section 3.2).
enum MediaQueryParser {
  static func parseList(_ values: [CSSComponentValue]) -> MediaQueryList {
    let meaningful = values.filter { !$0.isWhitespace }
    if meaningful.isEmpty { return MediaQueryList([]) }
    let entries = meaningful.split(separator: .comma, omittingEmptySubsequences: false)
    return MediaQueryList(entries.map { parseQuery(Array($0)) ?? .notAll })
  }

  /// The `<media-type>` production excludes these.
  private static let reservedTypes: Set<String> = ["and", "layer", "not", "only", "or"]

  /// `<media-condition> | [ not | only ]? <media-type> [ and
  /// <media-condition-without-or> ]?`
  static func parseQuery(_ values: [CSSComponentValue]) -> MediaQuery? {
    var cursor = ValueCursor(values)
    if let condition = cursor.attempt({ parseCondition(&$0, allowsOr: true) }), cursor.isAtEnd {
      return MediaQuery(condition: condition)
    }
    cursor = ValueCursor(values)
    var isNegated = false
    if cursor.consumeKeyword("not") {
      isNegated = true
    } else {
      _ = cursor.consumeKeyword("only")
    }
    guard let mediaType = cursor.consumeKeyword(), !reservedTypes.contains(mediaType) else {
      return nil
    }
    var condition: MediaCondition?
    if cursor.consumeKeyword("and") {
      guard let parsed = parseCondition(&cursor, allowsOr: false) else { return nil }
      condition = parsed
    }
    guard cursor.isAtEnd else { return nil }
    return MediaQuery(isNegated: isNegated, mediaType: mediaType, condition: condition)
  }

  /// `<media-condition>`, or `<media-condition-without-or>` when `allowsOr`
  /// is false.
  static func parseCondition(_ cursor: inout ValueCursor, allowsOr: Bool) -> MediaCondition? {
    if cursor.consumeKeyword("not") {
      return parseInParens(&cursor).map(MediaCondition.negation)
    }
    guard let first = parseInParens(&cursor) else { return nil }
    var terms = [first]
    let joiner = cursor.nextKeyword
    guard joiner == "and" || (allowsOr && joiner == "or") else { return first }
    while cursor.consumeKeyword(joiner ?? "") {
      guard let term = parseInParens(&cursor) else { return nil }
      terms.append(term)
    }
    return joiner == "and" ? .allOf(terms) : .anyOf(terms)
  }

  /// `( <media-condition> ) | ( <media-feature> ) | <general-enclosed>`
  private static func parseInParens(_ cursor: inout ValueCursor) -> MediaCondition? {
    switch cursor.next {
    case .block(let block) where block.kind == .parenthesis:
      _ = cursor.consume()
      var inner = ValueCursor(block.value)
      if let condition = inner.attempt({ parseCondition(&$0, allowsOr: true) }), inner.isAtEnd {
        return condition
      }
      if let feature = MediaFeatureParser.parse(block.value) {
        return .feature(feature)
      }
      return .generalEnclosed
    case .function:
      _ = cursor.consume()
      return .generalEnclosed
    default:
      return nil
    }
  }
}

extension Array where Element == CSSComponentValue {
  /// Splits at top-level tokens of one kind, such as commas.
  func split(separator: CSSToken.Kind, omittingEmptySubsequences: Bool) -> [ArraySlice<Element>] {
    split(omittingEmptySubsequences: omittingEmptySubsequences) { $0.tokenKind == separator }
  }
}
