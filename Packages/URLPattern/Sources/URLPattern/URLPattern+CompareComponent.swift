/// The proposed `URLPattern.compareComponent()`, which is not in the
/// standard: whatwg/urlpattern issue 61
/// (https://github.com/whatwg/urlpattern/issues/61), as Chromium implements
/// it (`url_pattern::Component::Compare` and `ComparePart`), and as
/// web-platform-tests' `urlpattern-compare.tentative.any.js` checks it.
extension URLPattern {
  /// -1, 0, or 1, as `left`'s `component` is less specific than, as
  /// specific as, or more specific than `right`'s: their part lists compared
  /// part by part, a missing part counting as empty fixed text.
  public static func compareComponent(
    _ component: Component,
    _ left: URLPattern,
    _ right: URLPattern
  ) -> Int {
    let leftParts = left.compiled(component).parts
    let rightParts = right.compiled(component).parts
    for (leftPart, rightPart) in zip(leftParts, rightParts) {
      let order = leftPart.specificityOrder(rightPart)
      if order != 0 { return order }
    }
    let empty = PatternPart(kind: .fixedText, value: "", modifier: .none)
    if leftParts.count < rightParts.count {
      return empty.specificityOrder(rightParts[leftParts.count])
    }
    if leftParts.count > rightParts.count {
      return leftParts[rightParts.count].specificityOrder(empty)
    }
    return 0
  }
}

extension PatternPart {
  /// -1, 0, or 1, comparing by kind (fixed text above a regexp group, above
  /// a segment wildcard, above a full wildcard), then modifier (none above
  /// `+`, above `?`, above `*`), then the prefix, value, and suffix by their
  /// UTF-8 bytes. The name does not count.
  fileprivate func specificityOrder(_ other: PatternPart) -> Int {
    let orders = [
      Self.order(kind.specificity, other.kind.specificity),
      Self.order(modifier.specificity, other.modifier.specificity),
      Self.order(prefix, other.prefix),
      Self.order(value, other.value),
      Self.order(suffix, other.suffix),
    ]
    return orders.first { $0 != 0 } ?? 0
  }

  private static func order(_ left: Int, _ right: Int) -> Int {
    left < right ? -1 : left == right ? 0 : 1
  }

  private static func order(_ left: String, _ right: String) -> Int {
    if left.utf8.elementsEqual(right.utf8) { return 0 }
    return left.utf8.lexicographicallyPrecedes(right.utf8) ? -1 : 1
  }
}

extension PatternPart.Kind {
  /// How much a part of this kind constrains what it matches.
  fileprivate var specificity: Int {
    switch self {
    case .fullWildcard: 0
    case .segmentWildcard: 1
    case .regexp: 2
    case .fixedText: 3
    }
  }
}

extension PatternPart.Modifier {
  /// How much this modifier constrains how often its part matches.
  fileprivate var specificity: Int {
    switch self {
    case .zeroOrMore: 0
    case .optional: 1
    case .oneOrMore: 2
    case .none: 3
    }
  }
}
