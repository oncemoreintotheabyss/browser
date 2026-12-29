import CSSParser

/// `<basic-shape>`, matched against its grammar: `inset()`, `rect()`,
/// `xywh()`, `circle()`, `ellipse()`, `polygon()`, `path()`, and `shape()`,
/// from [CSS Shapes 1](https://drafts.csswg.org/css-shapes-1/#basic-shape-functions).
/// Nothing draws or lays out a shape yet, so a match keeps the value as
/// written.
enum BasicShapeGrammar {
  /// Consumes the next component value when it is a basic shape.
  static func matches(_ cursor: inout ValueCursor) -> Bool {
    guard case .function(let function) = cursor.next else { return false }
    var arguments = ValueCursor(function.value)
    let isShape: Bool
    switch function.name.lowercased() {
    case "circle": isShape = circle(&arguments)
    case "ellipse": isShape = ellipse(&arguments)
    case "inset": isShape = inset(&arguments)
    case "path": isShape = path(&arguments)
    case "polygon": isShape = polygon(&arguments)
    case "rect": isShape = rect(&arguments)
    case "shape": isShape = ShapeFunctionGrammar.matches(&arguments)
    case "xywh": isShape = xywh(&arguments)
    default: isShape = false
    }
    guard isShape, arguments.isAtEnd else { return false }
    _ = cursor.consume()
    return true
  }

  /// `inset( <length-percentage>{1,4} [ round <'border-radius'> ]? )`.
  private static func inset(_ cursor: inout ValueCursor) -> Bool {
    var count = 0
    while count < 4, cursor.consumeLength(allowsPercentage: true) != nil { count += 1 }
    return count > 0 && roundedCorners(&cursor)
  }

  /// `rect( [ <length-percentage> | auto ]{4} [ round <'border-radius'> ]? )`.
  private static func rect(_ cursor: inout ValueCursor) -> Bool {
    for _ in 0..<4 {
      guard cursor.consumeKeyword("auto") || cursor.consumeLength(allowsPercentage: true) != nil
      else { return false }
    }
    return roundedCorners(&cursor)
  }

  /// `xywh( <length-percentage>{2} <length-percentage [0,∞]>{2} [ round <'border-radius'> ]? )`.
  private static func xywh(_ cursor: inout ValueCursor) -> Bool {
    for range in [ValueCursor.NumericRange.all, .all, .nonNegative, .nonNegative] {
      guard cursor.consumeLength(allowsPercentage: true, range: range) != nil else { return false }
    }
    return roundedCorners(&cursor)
  }

  /// `[ round <'border-radius'> ]?`, the last of the arguments.
  private static func roundedCorners(_ cursor: inout ValueCursor) -> Bool {
    guard cursor.consumeKeyword("round") else { return cursor.isAtEnd }
    return BorderRadiusProperties.shorthand(&cursor) != nil
  }

  /// `circle( <shape-radius>? [ at <position> ]? )`: one radius at most.
  private static func circle(_ cursor: inout ValueCursor) -> Bool {
    _ = shapeRadius(&cursor)
    return center(&cursor)
  }

  /// `ellipse( <shape-radius>{2}? [ at <position> ]? )`: two radii or none.
  private static func ellipse(_ cursor: inout ValueCursor) -> Bool {
    if shapeRadius(&cursor), !shapeRadius(&cursor) { return false }
    return center(&cursor)
  }

  /// `<length-percentage [0,∞]> | <radial-extent>`.
  private static func shapeRadius(_ cursor: inout ValueCursor) -> Bool {
    if let keyword = cursor.nextKeyword, radialExtents.contains(keyword) {
      _ = cursor.consume()
      return true
    }
    return cursor.consumeLength(allowsPercentage: true, range: .nonNegative) != nil
  }

  /// `<radial-extent>`.
  private static let radialExtents: Set<String> = [
    "closest-corner", "closest-side", "farthest-corner", "farthest-side",
  ]

  /// `[ at <position> ]?`, the last of the arguments.
  static func center(_ cursor: inout ValueCursor) -> Bool {
    guard cursor.consumeKeyword("at") else { return cursor.isAtEnd }
    return ObjectPositionProperty.parse(&cursor) != nil
  }

  /// `polygon( <'fill-rule'>? [ round <length> ]? , [ <length-percentage> <length-percentage> ]# )`.
  private static func polygon(_ cursor: inout ValueCursor) -> Bool {
    var hasPrelude = fillRule(&cursor)
    if cursor.consumeKeyword("round") {
      guard cursor.consumeLength(allowsPercentage: false, range: .nonNegative) != nil else {
        return false
      }
      hasPrelude = true
    }
    if hasPrelude, !cursor.consumeComma() { return false }
    repeat {
      guard cursor.consumeLength(allowsPercentage: true) != nil,
        cursor.consumeLength(allowsPercentage: true) != nil
      else { return false }
    } while cursor.consumeComma()
    return true
  }

  /// `path( <'fill-rule'>? , <string> )`, the string SVG path data.
  private static func path(_ cursor: inout ValueCursor) -> Bool {
    if fillRule(&cursor), !cursor.consumeComma() { return false }
    guard case .string(let data) = cursor.consume()?.tokenKind else { return false }
    return SVGPathDataGrammar.matches(data)
  }

  /// `nonzero | evenodd`.
  private static func fillRule(_ cursor: inout ValueCursor) -> Bool {
    cursor.consumeKeyword("nonzero") || cursor.consumeKeyword("evenodd")
  }
}
