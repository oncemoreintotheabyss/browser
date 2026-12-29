import CSSParser

/// The arguments of `shape()`, matched against
/// [CSS Shapes 1's grammar](https://drafts.csswg.org/css-shapes-1/#shape-function):
/// `<'fill-rule'>? from <position> , <shape-command>#`.
enum ShapeFunctionGrammar {
  /// Consumes `shape()`'s arguments, all of them when they match.
  static func matches(_ cursor: inout ValueCursor) -> Bool {
    _ = cursor.consumeKeyword("nonzero") || cursor.consumeKeyword("evenodd")
    guard cursor.consumeKeyword("from"), ObjectPositionProperty.parse(&cursor) != nil,
      cursor.consumeComma()
    else { return false }
    repeat {
      guard command(&cursor) else { return false }
    } while cursor.consumeComma()
    return cursor.isAtEnd
  }

  /// `<shape-command>`.
  private static func command(_ cursor: inout ValueCursor) -> Bool {
    switch cursor.consumeKeyword() {
    case "arc": arc(&cursor)
    case "close": true
    case "curve": curve(&cursor, controlPointsRequired: true)
    case "hline": axisLine(&cursor, keywords: ["center", "left", "right", "x-end", "x-start"])
    case "line", "move": endPoint(&cursor)
    case "smooth": curve(&cursor, controlPointsRequired: false)
    case "vline": axisLine(&cursor, keywords: ["bottom", "center", "top", "y-end", "y-start"])
    default: false
    }
  }

  /// `<command-end-point> = [ to <position> | by <coordinate-pair> ]`.
  private static func endPoint(_ cursor: inout ValueCursor) -> Bool {
    endPointIsAbsolute(&cursor) != nil
  }

  /// `<command-end-point>`, saying whether it was written with `to`.
  private static func endPointIsAbsolute(_ cursor: inout ValueCursor) -> Bool? {
    if cursor.consumeKeyword("to") {
      return ObjectPositionProperty.parse(&cursor) == nil ? nil : true
    }
    guard cursor.consumeKeyword("by"), coordinatePair(&cursor) else { return nil }
    return false
  }

  /// `hline` and `vline`: `[ to [ <length-percentage> | <keyword> ] | by <length-percentage> ]`.
  private static func axisLine(_ cursor: inout ValueCursor, keywords: Set<String>) -> Bool {
    if cursor.consumeKeyword("to") {
      if let keyword = cursor.nextKeyword, keywords.contains(keyword) {
        _ = cursor.consume()
        return true
      }
    } else if !cursor.consumeKeyword("by") {
      return false
    }
    return cursor.consumeLength(allowsPercentage: true) != nil
  }

  /// `curve` and `smooth`: an end point, then `with` and one control point,
  /// or for `curve` two separated by `/`. `curve` needs its control points;
  /// `smooth` may leave them out and allows only one.
  private static func curve(_ cursor: inout ValueCursor, controlPointsRequired: Bool) -> Bool {
    guard let isAbsolute = endPointIsAbsolute(&cursor) else { return false }
    guard cursor.consumeKeyword("with") else { return !controlPointsRequired }
    guard controlPoint(&cursor, allowsPosition: isAbsolute) else { return false }
    guard controlPointsRequired, cursor.consumeDelimiter("/") else { return true }
    return controlPoint(&cursor, allowsPosition: isAbsolute)
  }

  /// `<control-point> = [ <position> | <relative-control-point> ]` after
  /// `to`, and `<relative-control-point>` alone after `by`.
  private static func controlPoint(_ cursor: inout ValueCursor, allowsPosition: Bool) -> Bool {
    if cursor.attempt(relativeControlPoint) != nil { return true }
    return allowsPosition && ObjectPositionProperty.parse(&cursor) != nil
  }

  /// `<coordinate-pair> [ from [ start | end | origin ] ]?`.
  private static func relativeControlPoint(_ cursor: inout ValueCursor) -> Bool? {
    guard coordinatePair(&cursor) else { return nil }
    guard cursor.consumeKeyword("from") else { return true }
    let anchor = cursor.consumeKeyword()
    return anchor == "start" || anchor == "end" || anchor == "origin" ? true : nil
  }

  /// `arc <command-end-point> [ [ of <length-percentage>{1,2} ] && <arc-sweep>?
  /// && <arc-size>? && [ rotate <angle> ]? ]`.
  private static func arc(_ cursor: inout ValueCursor) -> Bool {
    guard endPoint(&cursor) else { return false }
    var seen: Set<String> = []
    while let keyword = cursor.nextKeyword, let part = arcPart(keyword), !seen.contains(part) {
      _ = cursor.consume()
      seen.insert(part)
      switch keyword {
      case "of":
        guard cursor.consumeLength(allowsPercentage: true) != nil else { return false }
        _ = cursor.consumeLength(allowsPercentage: true)
      case "rotate":
        guard cursor.consumeAngle() != nil else { return false }
      default: break
      }
    }
    return seen.contains("of")
  }

  /// Which of the arc's parts a keyword starts, each allowed once.
  private static func arcPart(_ keyword: String) -> String? {
    switch keyword {
    case "ccw", "cw": "sweep"
    case "large", "small": "size"
    case "of", "rotate": keyword
    default: nil
    }
  }

  /// `<coordinate-pair> = <length-percentage>{2}`.
  private static func coordinatePair(_ cursor: inout ValueCursor) -> Bool {
    cursor.consumeLength(allowsPercentage: true) != nil
      && cursor.consumeLength(allowsPercentage: true) != nil
  }
}
