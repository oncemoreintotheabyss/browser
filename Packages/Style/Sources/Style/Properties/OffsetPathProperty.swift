import CSSParser
import StyleOutput

/// `offset-path`: `none | <offset-path> || <coord-box>`, initially `none`,
/// not inherited; the path a box is moved along:
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#propdef-offset-path).
/// `<offset-path>` is `ray()`, a `<url>`, or a `<basic-shape>`. Nothing
/// moves boxes yet.
///
/// The declared value is its component values, checked against the grammar,
/// and read again with the element's lengths when it is computed (see
/// ``ShapeLengths``).
enum OffsetPathProperty {
  static let definition = PropertyDefinition.longhand(.offsetPath, parse)

  static func parse(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    ValueGrammar.matched { value(&$0, .placeholder) != nil }(&cursor)
  }

  /// The computed value, its lengths read by `lengths`.
  static func value(_ cursor: inout ValueCursor, _ lengths: ShapeLengths) -> OffsetPath? {
    if cursor.consumeKeyword("none") { return OffsetPath.none }
    var source: OffsetPathSource?
    var box: CoordinateBox?
    while !cursor.isAtEnd {
      if source == nil, let path = path(&cursor, lengths) {
        source = path
      } else if box == nil, let keyword = cursor.nextKeyword.flatMap(CoordinateBox.init) {
        _ = cursor.consume()
        box = keyword
      } else {
        break
      }
    }
    guard source != nil || box != nil else { return nil }
    return .path(source, box: box ?? .borderBox)
  }

  /// `ray() | <url> | <basic-shape>`.
  private static func path(_ cursor: inout ValueCursor, _ lengths: ShapeLengths)
    -> OffsetPathSource?
  {
    switch cursor.next {
    case .token(let token):
      guard case .url(let url) = token.kind else { return nil }
      _ = cursor.consume()
      return .url(url)
    case .function(let function):
      switch function.name.lowercased() {
      case "ray": return ray(&cursor, function, lengths).map(OffsetPathSource.ray)
      case "url", "src": return url(&cursor, function).map(OffsetPathSource.url)
      default: return BasicShapeGrammar(lengths: lengths).shape(&cursor).map(OffsetPathSource.shape)
      }
    default:
      return nil
    }
  }

  /// `url( <string> )` and `src( <string> )`.
  private static func url(_ cursor: inout ValueCursor, _ function: CSSFunction) -> String? {
    var arguments = ValueCursor(function.value)
    guard case .string(let url) = arguments.consume()?.tokenKind, arguments.isAtEnd else {
      return nil
    }
    _ = cursor.consume()
    return url
  }

  /// `ray( <angle> && <ray-size>? && contain? && [ at <position> ]? )`.
  private static func ray(
    _ cursor: inout ValueCursor, _ function: CSSFunction, _ lengths: ShapeLengths
  ) -> OffsetRay? {
    var arguments = ValueCursor(function.value)
    var degrees: Double?
    var size: OffsetRay.Size?
    var contains = false
    var position: BackgroundPosition?
    while !arguments.isAtEnd {
      if degrees == nil, let angle = arguments.consumeAngle() {
        degrees = angle
      } else if size == nil, let keyword = arguments.nextKeyword.flatMap(OffsetRay.Size.init) {
        _ = arguments.consume()
        size = keyword
      } else if !contains, arguments.consumeKeyword("contain") {
        contains = true
      } else if position == nil, arguments.consumeKeyword("at"),
        let center = lengths.position(&arguments)
      {
        position = center
      } else {
        return nil
      }
    }
    guard let degrees else { return nil }
    _ = cursor.consume()
    return OffsetRay(
      degrees: degrees, size: size ?? .closestSide, contains: contains, position: position)
  }
}
