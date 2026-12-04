import CSSParser

/// `background-color` and the `background` shorthand: CSS Backgrounds 3,
/// sections 2.2 and 2.10.
///
/// `StyleOutput` has no background images yet, so the shorthand is matched
/// against its whole grammar (an invalid `background` must still be
/// dropped) but only its color is kept. `background-position` is matched
/// loosely: one to four position keywords or lengths, without checking
/// which combinations `<bg-position>` allows.
enum BackgroundProperties {
  static let backgroundColor = PropertyDefinition.longhand(.backgroundColor, ValueGrammar.color)

  /// `<bg-layer>#? , <final-bg-layer>`. A color is only allowed in the
  /// last layer. Every other longhand of the shorthand is reset to its
  /// initial value, which for `background-color` is `transparent`.
  static let background = PropertyDefinition(
    longhands: [.physical(.backgroundColor)], parse: backgroundLayers)

  private static func backgroundLayers(_ cursor: inout ValueCursor) -> [DeclaredValue]? {
    var color: SpecifiedValue?
    var isFinalLayer = false
    while !isFinalLayer {
      guard let layerColor = layer(&cursor) else { return nil }
      isFinalLayer = !cursor.consumeComma()
      if let layerColor {
        guard isFinalLayer else { return nil }
        color = layerColor
      }
    }
    return [color.map(DeclaredValue.specified) ?? .cssWide(.initial)]
  }

  /// One layer, up to a comma or the end. The result is nil when the layer
  /// does not match, and otherwise holds the layer's color, if it has one.
  private static func layer(_ cursor: inout ValueCursor) -> SpecifiedValue?? {
    var parts = Set<String>()
    var color: SpecifiedValue?
    var boxes = 0
    while let next = cursor.next, next.tokenKind != .comma {
      if !parts.contains("image"), image(&cursor) {
        parts.insert("image")
      } else if !parts.contains("position"), position(&cursor) {
        parts.insert("position")
        if cursor.consumeDelimiter("/") {
          guard size(&cursor) else { return nil }
        }
      } else if !parts.contains("repeat"), repeatStyle(&cursor) {
        parts.insert("repeat")
      } else if !parts.contains("attachment"),
        ValueGrammar.keyword(&cursor, ["fixed", "local", "scroll"]) != nil
      {
        parts.insert("attachment")
      } else if boxes < 2,
        ValueGrammar.keyword(&cursor, ["border-box", "content-box", "padding-box"]) != nil
      {
        boxes += 1
      } else if color == nil, let value = cursor.attempt(ValueGrammar.color) {
        color = value
      } else {
        return nil
      }
    }
    guard !parts.isEmpty || boxes > 0 || color != nil else { return nil }
    return .some(color)
  }

  /// `<bg-image> = <image> | none`: a URL or an image function.
  private static func image(_ cursor: inout ValueCursor) -> Bool {
    switch cursor.next {
    case .token(let token):
      switch token.kind {
      case .url: break
      case .identifier(let name) where name.lowercased() == "none": break
      default: return false
      }
    case .function(let function):
      let name = function.name.lowercased()
      guard
        name == "url" || name == "image" || name == "image-set" || name == "cross-fade"
          || name.hasSuffix("gradient")
      else { return false }
    default:
      return false
    }
    _ = cursor.consume()
    return true
  }

  private static func position(_ cursor: inout ValueCursor) -> Bool {
    var count = 0
    while count < 4 {
      if ValueGrammar.keyword(&cursor, ["bottom", "center", "left", "right", "top"]) == nil,
        ValueGrammar.lengthPercentage(&cursor) == nil
      {
        break
      }
      count += 1
    }
    return count > 0
  }

  /// `<bg-size> = [ <length-percentage [0,∞]> | auto ]{1,2} | cover |
  /// contain`.
  private static func size(_ cursor: inout ValueCursor) -> Bool {
    if ValueGrammar.keyword(&cursor, ["contain", "cover"]) != nil { return true }
    var count = 0
    while count < 2,
      ValueGrammar.keyword(&cursor, ["auto"]) != nil
        || ValueGrammar.nonNegativeLengthPercentage(&cursor) != nil
    {
      count += 1
    }
    return count > 0
  }

  /// `<repeat-style> = repeat-x | repeat-y | <repetition>{1,2}`.
  private static func repeatStyle(_ cursor: inout ValueCursor) -> Bool {
    if ValueGrammar.keyword(&cursor, ["repeat-x", "repeat-y"]) != nil { return true }
    let repetitions: Set<String> = ["no-repeat", "repeat", "round", "space"]
    guard ValueGrammar.keyword(&cursor, repetitions) != nil else { return false }
    _ = ValueGrammar.keyword(&cursor, repetitions)
    return true
  }
}
