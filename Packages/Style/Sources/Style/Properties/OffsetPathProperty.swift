import CSSParser

/// `offset-path`: `none | <offset-path> || <coord-box>`, initially `none`,
/// not inherited; the path a box is moved along:
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#propdef-offset-path).
/// `<offset-path>` is `ray()`, a `<url>`, or a `<basic-shape>`. Nothing
/// moves boxes yet, and `StyleOutput` does not carry it, so a value is
/// kept as written once it matches.
enum OffsetPathProperty {
  static let property = UncarriedProperty(name: "offset-path", isInherited: false)

  static let definition = PropertyDefinition.uncarriedMatching(property, matches)

  static func matches(_ cursor: inout ValueCursor) -> Bool {
    if cursor.consumeKeyword("none") { return true }
    var hasPath = false
    var hasBox = false
    while !cursor.isAtEnd {
      if !hasPath, path(&cursor) {
        hasPath = true
      } else if !hasBox, let keyword = cursor.nextKeyword, coordinateBoxes.contains(keyword) {
        _ = cursor.consume()
        hasBox = true
      } else {
        break
      }
    }
    return hasPath || hasBox
  }

  /// `<coord-box>`.
  private static let coordinateBoxes: Set<String> = [
    "border-box", "content-box", "fill-box", "padding-box", "stroke-box", "view-box",
  ]

  /// `ray() | <url> | <basic-shape>`.
  private static func path(_ cursor: inout ValueCursor) -> Bool {
    switch cursor.next {
    case .token(let token):
      guard case .url = token.kind else { return false }
      _ = cursor.consume()
      return true
    case .function(let function):
      switch function.name.lowercased() {
      case "ray": return ray(&cursor, function)
      case "url", "src": return url(&cursor, function)
      default: return BasicShapeGrammar.matches(&cursor)
      }
    default:
      return false
    }
  }

  /// `url( <string> )` and `src( <string> )`.
  private static func url(_ cursor: inout ValueCursor, _ function: CSSFunction) -> Bool {
    var arguments = ValueCursor(function.value)
    guard case .string = arguments.consume()?.tokenKind, arguments.isAtEnd else { return false }
    _ = cursor.consume()
    return true
  }

  /// `ray( <angle> && <ray-size>? && contain? && [ at <position> ]? )`.
  private static func ray(_ cursor: inout ValueCursor, _ function: CSSFunction) -> Bool {
    var arguments = ValueCursor(function.value)
    var hasAngle = false
    var hasSize = false
    var hasContain = false
    var hasCenter = false
    while !arguments.isAtEnd {
      if !hasAngle, arguments.consumeAngle() != nil {
        hasAngle = true
      } else if !hasSize, let keyword = arguments.nextKeyword, raySizes.contains(keyword) {
        _ = arguments.consume()
        hasSize = true
      } else if !hasContain, arguments.consumeKeyword("contain") {
        hasContain = true
      } else if !hasCenter, arguments.consumeKeyword("at"),
        ObjectPositionProperty.parse(&arguments) != nil
      {
        hasCenter = true
      } else {
        return false
      }
    }
    guard hasAngle else { return false }
    _ = cursor.consume()
    return true
  }

  /// `<ray-size>`.
  private static let raySizes: Set<String> = [
    "closest-corner", "closest-side", "farthest-corner", "farthest-side", "sides",
  ]
}
