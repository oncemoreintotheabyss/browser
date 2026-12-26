import CSSParser
import Infra

/// `background`, already valid, as CSSOM writes its specified value: the longhands a
/// declaration sets, and the shorthand from its longhands (CSS Backgrounds 3, section 3.10).
enum BackgroundSpecifiedShorthand {
  /// The longhands' values in the order of `BackgroundProperties.shorthandLonghands`: each
  /// layer's part in each list, a part left out at its initial value, and the color from the
  /// final layer; nil when a part has no serialization here.
  static func longhandValues(of components: [CSSComponentValue]) -> [String]? {
    var layers: [BackgroundWrittenLayer] = []
    for layerComponents in components.split(whereSeparator: { $0.tokenKind == .comma }) {
      guard let layer = BackgroundWrittenLayer(Array(layerComponents)) else { return nil }
      layers.append(layer)
    }
    guard let last = layers.last else { return nil }
    func list(_ part: (BackgroundWrittenLayer) -> String) -> String {
      layers.map(part).joined(separator: ", ")
    }
    return [
      last.color ?? "transparent",
      list { $0.image ?? "none" },
      list { $0.positionX },
      list { $0.positionY },
      list { $0.size },
      list { $0.repeatStyle },
      list { $0.attachment ?? "scroll" },
      list { $0.origin },
      list { $0.clip },
    ]
  }

  /// The shorthand from its longhands' values, in the order of `longhandValues(of:)`: each
  /// layer's parts that are not at their initial values, as Blink writes them, the color last
  /// in the final layer, and `none` for a layer with nothing to write. Nil when the lists do
  /// not have one item for each layer.
  static func shorthandValue(_ values: [String]) -> String? {
    guard values.count == 9 else { return nil }
    let lists = values.dropFirst().map(BackgroundSpecifiedSerialization.topLevelLayers)
    let count = lists[0].count
    guard count > 0, lists.allSatisfy({ $0.count == count }) else { return nil }
    let layers = (0..<count).map { index in
      var parts = layerParts(lists.map { $0[index] })
      if index == count - 1, values[0] != "transparent" { parts.append(values[0]) }
      return parts.isEmpty ? "none" : parts.joined(separator: " ")
    }
    return layers.joined(separator: ", ")
  }

  /// One layer's image, position and size, repeat, attachment, and boxes, each left out at its
  /// initial value; the position is written when the size is, which can only follow it.
  private static func layerParts(_ layer: [String]) -> [String] {
    let image = layer[0]
    let positionX = layer[1]
    let positionY = layer[2]
    let size = layer[3]
    var parts: [String] = []
    if image != "none" { parts.append(image) }
    let position = self.position(positionX, positionY)
    if size != "auto" {
      parts.append("\(position) / \(size)")
    } else if positionX != "0%" || positionY != "0%" {
      parts.append(position)
    }
    if layer[4] != "repeat" { parts.append(layer[4]) }
    if layer[5] != "scroll" { parts.append(layer[5]) }
    parts += boxes(origin: layer[6], clip: layer[7])
    return parts
  }

  /// Both axes; an offset alone beside an axis offset from an edge is offset from its own
  /// default edge, `left` or `top`, as the four-value syntax needs.
  private static func position(_ horizontal: String, _ vertical: String) -> String {
    let isEdgeOffset = horizontal.contains(" ") || vertical.contains(" ")
    guard isEdgeOffset else { return "\(horizontal) \(vertical)" }
    return "\(anchored(horizontal, edge: "left")) \(anchored(vertical, edge: "top"))"
  }

  private static func anchored(_ axis: String, edge: String) -> String {
    let isKeyword = axis.first?.isLetter == true && !axis.contains("(")
    return axis.contains(" ") || isKeyword ? axis : "\(edge) \(axis)"
  }

  /// The origin and the clip: nothing when both are initial, one box for both, and a clip
  /// that is not a box an origin can be (`border-area`) alone when the origin is `border-box`.
  private static func boxes(origin: String, clip: String) -> [String] {
    let isVisualBox = BackgroundWrittenLayer.originBoxes.contains(clip)
    switch (origin, clip) {
    case ("padding-box", "border-box"): return []
    case ("border-box", _) where !isVisualBox: return [clip]
    case _ where origin == clip: return [origin]
    default: return [origin, clip]
    }
  }
}
