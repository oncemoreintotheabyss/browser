import CSSParser
import Foundation
import Infra

/// `background-position`, `background-size`, `background-repeat`, and `background-clip` values,
/// already valid, as CSSOM writes their specified values, one layer after another, as browsers
/// write them; `object-position` as a position of one layer.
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
        case "background-clip": clip(parts)
        case "background-position", "object-position": position(parts)
        case "background-position-x", "background-position-y": join(parts)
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

  /// A `transform-origin`: a position of one or two parts, then its depth when there is one.
  static func transformOrigin(of components: [CSSComponentValue]) -> String? {
    guard let position = position(of: Array(components.prefix(2))) else { return nil }
    guard components.count == 3 else { return position }
    guard let depth = SpecifiedComponent.length(components[2]) else { return nil }
    return depth == "0px" ? position : position + " " + depth
  }

  private static func part(_ component: CSSComponentValue) -> String? {
    if case .identifier(let keyword) = component.tokenKind { return keyword.asciiLowercased() }
    return SpecifiedComponent.length(component)
  }

  /// `background-position` as the values of `background-position-x` and `-y`: each layer's
  /// horizontal part, then each layer's vertical part.
  static func axisValues(of components: [CSSComponentValue]) -> [String]? {
    var horizontal: [String] = []
    var vertical: [String] = []
    for layer in components.split(whereSeparator: { $0.tokenKind == .comma }) {
      let parts = layer.compactMap(part)
      guard parts.count == layer.count, !parts.isEmpty else { return nil }
      let groups = positionGroups(parts)
      horizontal.append(join(groups[0]))
      vertical.append(join(groups[1]))
    }
    return [horizontal.joined(separator: ", "), vertical.joined(separator: ", ")]
  }

  /// `background-position` from the values of `background-position-x` and `-y`, layer by
  /// layer, the shorter list repeated; nil when a list cannot be split into layers.
  static func shorthandPosition(horizontal: String, vertical: String) -> String? {
    let horizontalLayers = topLevelLayers(horizontal)
    let verticalLayers = topLevelLayers(vertical)
    guard !horizontalLayers.isEmpty, !verticalLayers.isEmpty else { return nil }
    let count = max(horizontalLayers.count, verticalLayers.count)
    return (0..<count).map { layer in
      horizontalLayers[layer % horizontalLayers.count] + " "
        + verticalLayers[layer % verticalLayers.count]
    }.joined(separator: ", ")
  }

  /// A list's items, split at the commas outside parentheses.
  static func topLevelLayers(_ text: String) -> [String] {
    var layers: [String] = []
    var current = ""
    var depth = 0
    for character in text {
      if character == "(" { depth += 1 }
      if character == ")" { depth -= 1 }
      if character == ",", depth == 0 {
        layers.append(current.trimmingCharacters(in: .whitespaces))
        current = ""
      } else {
        current.append(character)
      }
    }
    layers.append(current.trimmingCharacters(in: .whitespaces))
    return layers.filter { !$0.isEmpty }
  }

  /// The horizontal part, then the vertical, each a keyword, an offset, or both; a value of one
  /// part has `center` on the other axis.
  private static func position(_ parts: [String]) -> String {
    positionGroups(parts).map(join).joined(separator: " ")
  }

  /// The horizontal parts, then the vertical parts, of one layer's position.
  static func positionGroups(_ parts: [String]) -> [[String]] {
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
    return groups
  }

  static func size(_ parts: [String]) -> String {
    if parts.count == 2 { return parts[0] == "auto" && parts[1] == "auto" ? "auto" : join(parts) }
    return ["auto", "contain", "cover"].contains(parts[0]) ? parts[0] : "\(parts[0]) auto"
  }

  /// `<bg-clip> = <visual-box> | border-area || text`: `border-area` before `text`, the order of
  /// the grammar (CSS Backgrounds 4).
  static func clip(_ parts: [String]) -> String {
    parts.count == 2 ? "border-area text" : parts[0]
  }

  static func repeatStyle(_ parts: [String]) -> String {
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
