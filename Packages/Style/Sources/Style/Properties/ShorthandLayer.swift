import StyleOutput

/// One layer of the `background` shorthand: `<bg-image> || <bg-position> [
/// / <bg-size> ]? || <repeat-style> || <attachment> || <visual-box> ||
/// <visual-box>`, and a color in the final layer.
struct ShorthandLayer {
  var image: BackgroundLayerValue?
  var position: BackgroundLayerValue?
  var size: BackgroundLayerValue?
  var repeatStyle: BackgroundLayerValue?
  var hasAttachment = false
  var boxes: [BackgroundBox] = []
  var color: SpecifiedValue?

  /// One layer, up to a comma or the end; nil when it does not match.
  static func parse(_ cursor: inout ValueCursor) -> Self? {
    var layer = Self()
    while let next = cursor.next, next.tokenKind != .comma {
      guard layer.take(&cursor) else { return nil }
    }
    let isEmpty =
      layer.image == nil && layer.position == nil && layer.repeatStyle == nil
      && !layer.hasAttachment && layer.boxes.isEmpty && layer.color == nil
    return isEmpty ? nil : layer
  }

  /// Takes the next part of the layer, or answers false when it fits none.
  private mutating func take(_ cursor: inout ValueCursor) -> Bool {
    if image == nil, let value = cursor.attempt(BackgroundGrammar.image) {
      image = value
    } else if position == nil, let value = cursor.attempt(BackgroundGrammar.position) {
      position = value
      if cursor.consumeDelimiter("/") {
        guard let value = cursor.attempt(BackgroundGrammar.size) else { return false }
        size = value
      }
    } else if repeatStyle == nil, let value = cursor.attempt(BackgroundGrammar.repeatStyle) {
      repeatStyle = value
    } else if !hasAttachment, ValueGrammar.keyword(&cursor, ["fixed", "local", "scroll"]) != nil {
      hasAttachment = true
    } else if boxes.count < 2, case .box(let box)? = cursor.attempt(BackgroundGrammar.box) {
      boxes.append(box)
    } else if color == nil, let value = cursor.attempt(ValueGrammar.color) {
      color = value
    } else {
      return false
    }
    return true
  }

  /// The declared values of image, position, size, repeat, origin, and
  /// clip, each a list with one value per layer, initial values filling
  /// what a layer leaves out.
  static func longhandValues(of layers: [Self]) -> [DeclaredValue] {
    let images = layers.map { $0.image ?? .image(.none) }
    let positions = layers.map {
      $0.position ?? .position(horizontal: .near, vertical: .near)
    }
    let sizes = layers.map { $0.size ?? .size(.explicit(width: nil, height: nil)) }
    let repeats = layers.map { $0.repeatStyle ?? .repeatStyle(.repeat) }
    let origins = layers.map { BackgroundLayerValue.box($0.boxes.first ?? .paddingBox) }
    let clips = layers.map { layer -> BackgroundLayerValue in
      .box(layer.boxes.count == 2 ? layer.boxes[1] : layer.boxes.first ?? .borderBox)
    }
    return [images, positions, sizes, repeats, origins, clips].map {
      .specified(.backgroundLayers($0))
    }
  }
}
