import CSSParser
import Foundation
import Infra

/// `background-position`, `background-size`, and `background-repeat` values, already valid, as
/// CSSOM writes their specified values, one layer after another, as browsers write them;
/// `object-position` as a position of one layer.
enum BackgroundSpecifiedSerialization {
  /// The value of the longhand `name`, the value without white space, or nil for another
  /// property or when a part has no serialization here.
  static func value(of name: String, _ components: [CSSComponentValue]) -> String? {
    var layers: [String] = []
    for layer in components.split(whereSeparator: { $0.tokenKind == .comma }) {
      let parts = layer.compactMap(part)
      guard parts.count == layer.count, !parts.isEmpty else { return nil }
      let text: String? =
        switch name {
        case "background-position", "object-position": position(parts)
        case "background-repeat": repeatStyle(parts)
        case "background-size": size(parts)
        default: nil
        }
      guard let text else { return nil }
      layers.append(text)
    }
    return layers.joined(separator: ", ")
  }

  /// A position of one layer, such as a gradient's after `at`; nil when a part has no
  /// serialization here.
  static func position(of components: [CSSComponentValue]) -> String? {
    let parts = components.compactMap(part)
    guard parts.count == components.count, !parts.isEmpty else { return nil }
    return position(parts)
  }

  private static func part(_ component: CSSComponentValue) -> String? {
    if case .identifier(let keyword) = component.tokenKind { return keyword.asciiLowercased() }
    return SpecifiedComponent.length(component)
  }

  /// The horizontal part, then the vertical, each a keyword, an offset, or both; a value of one
  /// part has `center` on the other axis.
  private static func position(_ parts: [String]) -> String {
    var groups: [[String]] = []
    for part in parts {
      if isKeyword(part) || parts.count < 3 {
        groups.append([part])
      } else if let last = groups.indices.last {
        groups[last].append(part)
      }
    }
    if groups.count == 1 {
      groups = isVertical(groups[0][0]) ? [["center"], groups[0]] : [groups[0], ["center"]]
    } else if isVertical(groups[0][0]) || isHorizontal(groups[1][0]) {
      groups.reverse()
    }
    return groups.map { $0.joined(separator: " ") }.joined(separator: " ")
  }

  private static func size(_ parts: [String]) -> String {
    if parts.count == 2 { return parts[0] == "auto" && parts[1] == "auto" ? "auto" : join(parts) }
    return ["auto", "contain", "cover"].contains(parts[0]) ? parts[0] : "\(parts[0]) auto"
  }

  private static func repeatStyle(_ parts: [String]) -> String {
    guard parts.count == 2 else { return parts[0] }
    switch (parts[0], parts[1]) {
    case ("repeat", "no-repeat"): return "repeat-x"
    case ("no-repeat", "repeat"): return "repeat-y"
    case (let horizontal, let vertical) where horizontal == vertical: return horizontal
    default: return join(parts)
    }
  }

  private static func join(_ parts: [String]) -> String { parts.joined(separator: " ") }

  /// Whether a part is a keyword rather than an offset, which is a number with a unit or a math
  /// function.
  private static func isKeyword(_ part: String) -> Bool {
    guard let first = part.unicodeScalars.first else { return false }
    return CharacterSet.letters.contains(first) && !part.contains("(")
  }

  private static func isHorizontal(_ part: String) -> Bool {
    ["left", "right", "x-end", "x-start"].contains(part)
  }

  private static func isVertical(_ part: String) -> Bool {
    ["bottom", "top", "y-end", "y-start"].contains(part)
  }
}
