import CSSParser
import StyleOutput

/// `background-color`, the layer properties, and the `background`
/// shorthand: CSS Backgrounds 3, sections 2.2 to 2.10.
///
/// `background-attachment` is matched by the shorthand but not kept: only
/// `scroll` is drawn.
enum BackgroundProperties {
  static let backgroundColor = PropertyDefinition.longhand(.backgroundColor, ValueGrammar.color)
  static let backgroundClip = layers(.backgroundClip, BackgroundGrammar.box)
  static let backgroundImage = layers(.backgroundImage, BackgroundGrammar.image)
  static let backgroundOrigin = layers(.backgroundOrigin, BackgroundGrammar.box)
  static let backgroundPosition = layers(.backgroundPosition, BackgroundGrammar.position)
  static let backgroundRepeat = layers(.backgroundRepeat, BackgroundGrammar.repeatStyle)
  static let backgroundSize = layers(.backgroundSize, BackgroundGrammar.size)

  /// The longhands `background` sets, in the order its parser returns them.
  static let shorthandLonghands: [StyleProperty] = [
    .backgroundColor, .backgroundImage, .backgroundPosition, .backgroundSize,
    .backgroundRepeat, .backgroundOrigin, .backgroundClip,
  ]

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
