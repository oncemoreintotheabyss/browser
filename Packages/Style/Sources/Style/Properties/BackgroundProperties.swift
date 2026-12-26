import CSSParser
import StyleOutput

/// `background-color`, the layer properties, and the `background` and
/// `background-position` shorthands: CSS Backgrounds 3, sections 2.2 to
/// 2.10, and CSS Backgrounds 4's `background-position-x` and `-y`.
enum BackgroundProperties {
  static let backgroundAttachment = layers(.backgroundAttachment, BackgroundGrammar.attachment)
  static let backgroundColor = PropertyDefinition.longhand(.backgroundColor, ValueGrammar.color)
  static let backgroundClip = layers(.backgroundClip, BackgroundGrammar.clip)
  static let backgroundImage = layers(.backgroundImage, BackgroundGrammar.image)
  static let backgroundOrigin = layers(.backgroundOrigin, BackgroundGrammar.box)
  static let backgroundPositionX = layers(.backgroundPositionX, BackgroundGrammar.positionX)
  static let backgroundPositionY = layers(.backgroundPositionY, BackgroundGrammar.positionY)
  static let backgroundRepeat = layers(.backgroundRepeat, BackgroundGrammar.repeatStyle)
  static let backgroundSize = layers(.backgroundSize, BackgroundGrammar.size)

  /// `<bg-position>#`, each layer's two axes to `background-position-x` and `-y`.
  static let backgroundPosition = PropertyDefinition(
    longhands: [.physical(.backgroundPositionX), .physical(.backgroundPositionY)]
  ) { cursor in
    var positions: [(PositionOffset, PositionOffset)] = []
    repeat {
      guard case .position(let horizontal, let vertical)? = BackgroundGrammar.position(&cursor)
      else { return nil }
      positions.append((horizontal, vertical))
    } while cursor.consumeComma()
    return axes(of: positions)
  }

  /// The longhands `background` sets, in the order its parser returns them.
  static let shorthandLonghands: [StyleProperty] = [
    .backgroundColor, .backgroundImage, .backgroundPositionX, .backgroundPositionY,
    .backgroundSize, .backgroundRepeat, .backgroundAttachment, .backgroundOrigin,
    .backgroundClip,
  ]

  /// The declared values of `background-position-x` and `-y` for a list of positions.
  static func axes(of positions: [(PositionOffset, PositionOffset)]) -> [DeclaredValue] {
    [
      .specified(.backgroundLayers(positions.map { .offset($0.0) })),
      .specified(.backgroundLayers(positions.map { .offset($0.1) })),
    ]
  }

  /// `<bg-layer>#? , <final-bg-layer>`. A color is only allowed in the
  /// last layer. "Omitted values are set to their initial value"; one
  /// `<visual-box>` sets both `background-origin` and `background-clip`,
  /// two set them in that order.
  static let background = PropertyDefinition(
    longhands: shorthandLonghands.map(PropertyID.physical), parse: backgroundLayers)

  /// A comma-separated list of one layer value each.
  private static func layers(
    _ property: StyleProperty,
    _ parse: @escaping @Sendable (inout ValueCursor) -> BackgroundLayerValue?
  ) -> PropertyDefinition {
    .longhand(property) { cursor in
      var values: [BackgroundLayerValue] = []
      repeat {
        guard let value = parse(&cursor) else { return nil }
        values.append(value)
      } while cursor.consumeComma()
      return .backgroundLayers(values)
    }
  }

  private static func backgroundLayers(_ cursor: inout ValueCursor) -> [DeclaredValue]? {
    var layers: [ShorthandLayer] = []
    var isFinalLayer = false
    while !isFinalLayer {
      guard let layer = ShorthandLayer.parse(&cursor) else { return nil }
      isFinalLayer = !cursor.consumeComma()
      guard layer.color == nil || isFinalLayer else { return nil }
      layers.append(layer)
    }
    let color = layers.last?.color.map(DeclaredValue.specified) ?? .cssWide(.initial)
    return [color] + ShorthandLayer.longhandValues(of: layers)
  }
}
