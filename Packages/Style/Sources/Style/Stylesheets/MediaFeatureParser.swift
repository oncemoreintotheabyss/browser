import CSSParser

/// Parses `<media-feature>`, the contents of its parentheses: Media
/// Queries 4, section 3.
///
/// `<mf-plain> | <mf-boolean> | <mf-range>`. `min-` and `max-` prefixes on
/// a plain feature become `>=` and `<=`; on a feature that is not a range
/// feature they leave an unknown name, which evaluates to unknown.
enum MediaFeatureParser {
  static func parse(_ values: [CSSComponentValue]) -> MediaFeatureTest? {
    let items = values.filter { !$0.isWhitespace }
    guard !items.isEmpty else { return nil }
    if items.count == 1, let name = identifier(items[0]) {
      return MediaFeatureTest(name: name, form: .boolean)
    }
    if let name = identifier(items[0]), items.count >= 3, items[1].tokenKind == .colon {
      guard let value = value(items[2...]) else { return nil }
      return plain(name: name, value: value)
    }
    return range(items)
  }

  private static func plain(name: String, value: MediaFeatureValue) -> MediaFeatureTest {
    for (prefix, relation) in [
      ("min-", MediaFeatureTest.Relation.greaterOrEqual), ("max-", .lessOrEqual),
    ]
    where name.hasPrefix(prefix) {
      let base = String(name.dropFirst(prefix.count))
      if let feature = MediaFeature(rawValue: base), feature.isRange {
        let comparison = MediaFeatureTest.Comparison(relation: relation, value: value)
        return MediaFeatureTest(name: base, form: .comparisons([comparison]))
      }
    }
    let comparison = MediaFeatureTest.Comparison(relation: .equal, value: value)
    return MediaFeatureTest(name: name, form: .comparisons([comparison]))
  }

  /// `name op value`, `value op name`, and `value op name op value`, where
  /// both operators of the last form point the same way.
  private static func range(_ items: [CSSComponentValue]) -> MediaFeatureTest? {
    var position = 0
    var pieces: [Piece] = []
    while position < items.count {
      if let (relation, length) = comparison(items, at: position) {
        pieces.append(.relation(relation))
        position += length
        continue
      }
      var end = position + 1
      if end + 1 < items.count, items[end].tokenKind == .delimiter("/") { end += 2 }
      pieces.append(.operand(Array(items[position..<end])))
      position = end
    }
    return rangeTest(pieces)
  }

  private enum Piece {
    case operand([CSSComponentValue])
    case relation(MediaFeatureTest.Relation)
  }

  private static func rangeTest(_ pieces: [Piece]) -> MediaFeatureTest? {
    switch pieces.count {
    case 3:
      guard case .operand(let left) = pieces[0], case .relation(let relation) = pieces[1],
        case .operand(let right) = pieces[2]
      else { return nil }
      if left.count == 1, let name = identifier(left[0]), let value = value(right[...]) {
        return MediaFeatureTest(
          name: name, form: .comparisons([.init(relation: relation, value: value)]))
      }
      if right.count == 1, let name = identifier(right[0]), let value = value(left[...]) {
        return MediaFeatureTest(
          name: name, form: .comparisons([.init(relation: relation.flipped, value: value)]))
      }
      return nil
    case 5:
      guard case .operand(let low) = pieces[0], case .relation(let first) = pieces[1],
        case .operand(let middle) = pieces[2], case .relation(let second) = pieces[3],
        case .operand(let high) = pieces[4], middle.count == 1,
        let name = identifier(middle[0]), let lowValue = value(low[...]),
        let highValue = value(high[...])
      else { return nil }
      let isLess = [first, second].allSatisfy { $0 == .less || $0 == .lessOrEqual }
      let isGreater = [first, second].allSatisfy { $0 == .greater || $0 == .greaterOrEqual }
      guard isLess || isGreater else { return nil }
      return MediaFeatureTest(
        name: name,
        form: .comparisons([
          .init(relation: first.flipped, value: lowValue),
          .init(relation: second, value: highValue),
        ]))
    default:
      return nil
    }
  }

  /// `<mf-lt> | <mf-gt> | <mf-eq>` at `position`, and how many component
  /// values it takes.
  private static func comparison(_ items: [CSSComponentValue], at position: Int)
    -> (MediaFeatureTest.Relation, Int)?
  {
    let hasEquals = position + 1 < items.count && items[position + 1].tokenKind == .delimiter("=")
    switch items[position].tokenKind {
    case .delimiter("<"): return hasEquals ? (.lessOrEqual, 2) : (.less, 1)
    case .delimiter(">"): return hasEquals ? (.greaterOrEqual, 2) : (.greater, 1)
    case .delimiter("="): return (.equal, 1)
    default: return nil
    }
  }

  private static func identifier(_ value: CSSComponentValue) -> String? {
    if case .identifier(let name) = value.tokenKind { name.lowercased() } else { nil }
  }

  /// `<mf-value> = <number> | <dimension> | <ident> | <ratio>`, which must
  /// be all of `values`.
  private static func value(_ values: ArraySlice<CSSComponentValue>) -> MediaFeatureValue? {
    let items = Array(values)
    if items.count == 3, case .number(let numerator) = items[0].tokenKind,
      items[1].tokenKind == .delimiter("/"), case .number(let denominator) = items[2].tokenKind
    {
      return .ratio(numerator.value, denominator.value)
    }
    guard items.count == 1 else { return nil }
    switch items[0].tokenKind {
    case .number(let number): return .number(number.value)
    case .dimension(let number, let unit): return .dimension(number.value, unit: unit)
    case .identifier(let name): return .identifier(name.lowercased())
    default: return nil
    }
  }
}
