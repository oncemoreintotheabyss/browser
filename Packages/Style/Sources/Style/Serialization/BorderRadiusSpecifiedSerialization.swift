import CSSParser

/// `border-radius`, already valid, as CSSOM writes its specified value: each corner from the
/// lists before and after the slash, and the shorthand back from its corners, each list in its
/// shortest form and the vertical one left out when it is the horizontal one.
enum BorderRadiusSpecifiedSerialization {
  /// The corners, top-left, top-right, bottom-right, and bottom-left: one value for a circular
  /// corner, two for an elliptical one.
  static func longhandValues(_ components: [CSSComponentValue]) -> [String]? {
    let lists = components.split(whereSeparator: { $0.tokenKind == .delimiter("/") })
    guard (1...2).contains(lists.count), let horizontal = corners(lists[0]),
      let vertical = lists.count == 2 ? corners(lists[1]) : horizontal
    else { return nil }
    return zip(horizontal, vertical).map { $0 == $1 ? $0 : "\($0) \($1)" }
  }

  /// The shorthand from its corners' values, in the order `longhandValues(_:)` gives them.
  static func shorthandValue(_ corners: [String]) -> String {
    let radii = corners.map { $0.split(separator: " ").map(String.init) }
    let horizontal = BoxShorthandSerialization.shortestSides(radii.map { $0[0] })
    let vertical = BoxShorthandSerialization.shortestSides(radii.map { $0.last ?? $0[0] })
    return horizontal == vertical ? horizontal : "\(horizontal) / \(vertical)"
  }

  /// One list spread over the four corners as `margin` spreads over the sides.
  private static func corners(_ list: ArraySlice<CSSComponentValue>) -> [String]? {
    let values = list.compactMap(SpecifiedComponent.length)
    guard values.count == list.count, (1...4).contains(values.count) else { return nil }
    return switch values.count {
    case 1: Array(repeating: values[0], count: 4)
    case 2: [values[0], values[1], values[0], values[1]]
    case 3: [values[0], values[1], values[2], values[1]]
    default: values
    }
  }
}
