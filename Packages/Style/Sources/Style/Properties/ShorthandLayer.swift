import StyleOutput

/// One layer of the `background` shorthand: `<bg-image> || <bg-position> [
/// / <bg-size> ]? || <repeat-style> || <attachment> || <visual-box> ||
/// <visual-box>`, and a color in the final layer; CSS Backgrounds 4 lets
/// `border-area` and `text` stand for the clip beside at most one box.
struct ShorthandLayer {
  var image: BackgroundLayerValue?
  var position: BackgroundLayerValue?
  var size: BackgroundLayerValue?
  var repeatStyle: BackgroundLayerValue?
  var attachment: BackgroundLayerValue?
  var boxes: [BackgroundBox] = []
  /// `border-area`, `text`, or both, as written.
  var clipShapes: Set<BackgroundClip> = []
  var color: SpecifiedValue?

  /// One layer, up to a comma or the end; nil when it does not match.
  static func parse(_ cursor: inout ValueCursor) -> Self? {
    var layer = Self()
    while let next = cursor.next, next.tokenKind != .comma {
      guard layer.take(&cursor) else { return nil }
    }
    let isEmpty =
      layer.image == nil && layer.position == nil && layer.repeatStyle == nil
      && layer.attachment == nil && layer.boxes.isEmpty && layer.clipShapes.isEmpty
      && layer.color == nil
    let hasTooManyClips = !layer.clipShapes.isEmpty && layer.boxes.count > 1
    return isEmpty || hasTooManyClips ? nil : layer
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
    } else if attachment == nil, let value = cursor.attempt(BackgroundGrammar.attachment) {
      attachment = value
    } else if boxes.count < 2, case .box(let box)? = cursor.attempt(BackgroundGrammar.box) {
      boxes.append(box)
    } else if let shape = cursor.attempt(BackgroundGrammar.clipShape),
      !clipShapes.contains(shape)
    {
      clipShapes.insert(shape)
    } else if color == nil, let value = cursor.attempt(ValueGrammar.color) {
      color = value
    } else {
      return false
    }
    return true
  }

  /// The declared values of image, position x and y, size, repeat,
  /// attachment, origin, and clip, each a list with one value per layer,
  /// initial values filling what a layer leaves out.
  static func longhandValues(of layers: [Self]) -> [DeclaredValue] {
    let images = layers.map { $0.image ?? .image(.none) }
    let positions = layers.map { layer -> (PositionOffset, PositionOffset) in
      guard case .position(let horizontal, let vertical)? = layer.position else {
        return (.near, .near)
      }
      return (horizontal, vertical)
    }
    let sizes = layers.map { $0.size ?? .size(.explicit(width: nil, height: nil)) }
    let repeats = layers.map { $0.repeatStyle ?? .repeatStyle(.repeat) }
    let attachments = layers.map { $0.attachment ?? .attachment(.scroll) }
    let origins = layers.map { BackgroundLayerValue.box($0.origin) }
    let clips = layers.map { BackgroundLayerValue.clip($0.clip) }
    let lists: [[BackgroundLayerValue]] = [sizes, repeats, attachments, origins, clips]
    return [.specified(.backgroundLayers(images))]
      + BackgroundProperties.axes(of: positions)
      + lists.map { .specified(.backgroundLayers($0)) }
  }

  /// The first box, which sets both the origin and the clip when it is alone; `border-box`
  /// beside only `border-area` or `text`, which no origin can be.
  private var origin: BackgroundBox {
    boxes.first ?? (clipShapes.isEmpty ? .paddingBox : .borderBox)
  }

  /// `border-area`, `text`, or both when given, else the second box, else the first.
  private var clip: BackgroundClip {
    switch (clipShapes.contains(.borderArea), clipShapes.contains(.text)) {
    case (true, true): return .borderAreaText
    case (true, false): return .borderArea
    case (false, true): return .text
    case (false, false):
      let box = boxes.count == 2 ? boxes[1] : boxes.first ?? .borderBox
      return BackgroundClip(rawValue: box.rawValue) ?? .borderBox
    }
  }
}
