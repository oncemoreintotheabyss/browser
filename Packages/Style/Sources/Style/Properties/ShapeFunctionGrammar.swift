import CSSParser
import StyleOutput

/// The arguments of `shape()`, read from
/// [CSS Shapes 1's grammar](https://drafts.csswg.org/css-shapes-1/#shape-function):
/// `<'fill-rule'>? from <position> , <shape-command>#`.
struct ShapeFunctionGrammar {
  let lengths: ShapeLengths

  /// Consumes `shape()`'s arguments, all of them when they match.
  func shape(_ cursor: inout ValueCursor) -> ShapeFunction? {
    let fillRule = BasicShapeGrammar.fillRule(&cursor) ?? .nonzero
    guard cursor.consumeKeyword("from"), let start = lengths.position(&cursor),
      cursor.consumeComma()
    else { return nil }
    var commands: [ShapeCommand] = []
    repeat {
      guard let command = command(&cursor) else { return nil }
      commands.append(command)
    } while cursor.consumeComma()
    guard cursor.isAtEnd else { return nil }
    return ShapeFunction(fillRule: fillRule, start: start, commands: commands)
  }

  /// `<shape-command>`.
  private func command(_ cursor: inout ValueCursor) -> ShapeCommand? {
    switch cursor.consumeKeyword() {
    case "arc": arc(&cursor)
    case "close": .close
    case "curve": curve(&cursor)
    case "hline":
      axisLine(&cursor, keywords: ["center", "left", "right", "x-end", "x-start"], \.horizontal)
        .map { .horizontalLine(offset: $0.offset, isRelative: $0.isRelative) }
    case "line": endPoint(&cursor).map { .line(end: $0) }
    case "move": endPoint(&cursor).map { .move(end: $0) }
    case "smooth": smooth(&cursor)
    case "vline":
      axisLine(&cursor, keywords: ["bottom", "center", "top", "y-end", "y-start"], \.vertical)
        .map { .verticalLine(offset: $0.offset, isRelative: $0.isRelative) }
    default: nil
    }
  }

  /// `<command-end-point> = [ to <position> | by <coordinate-pair> ]`.
  private func endPoint(_ cursor: inout ValueCursor) -> ShapeEndPoint? {
    if cursor.consumeKeyword("to") {
      return lengths.position(&cursor).map { ShapeEndPoint($0) }
    }
    guard cursor.consumeKeyword("by") else { return nil }
    return lengths.coordinatePair(&cursor).map { ShapeEndPoint($0, isRelative: true) }
  }

  /// `hline` and `vline`: `[ to [ <length-percentage> | <keyword> ] | by <length-percentage> ]`.
  private func axisLine(
    _ cursor: inout ValueCursor, keywords: Set<String>,
    _ axis: KeyPath<BackgroundPosition, LengthPercentage>
  ) -> (offset: LengthPercentage, isRelative: Bool)? {
    let isRelative = cursor.consumeKeyword("by")
    guard isRelative || cursor.consumeKeyword("to") else { return nil }
    if !isRelative, let keyword = cursor.nextKeyword {
      guard keywords.contains(keyword) else { return nil }
      _ = cursor.consume()
      return lengths.position(ofKeyword: keyword).map { ($0[keyPath: axis], false) }
    }
    return lengths.lengthPercentage(&cursor).map { ($0, isRelative) }
  }

  /// `curve`: an end point, then `with` and one control point, or two
  /// separated by `/`.
  private func curve(_ cursor: inout ValueCursor) -> ShapeCommand? {
    guard let end = endPoint(&cursor), cursor.consumeKeyword("with"),
      let first = controlPoint(&cursor, of: end)
    else { return nil }
    guard cursor.consumeDelimiter("/") else {
      return .curve(end: end, first: first, second: nil)
    }
    return controlPoint(&cursor, of: end).map { .curve(end: end, first: first, second: $0) }
  }

  /// `smooth`: an end point, then maybe `with` and one control point.
  private func smooth(_ cursor: inout ValueCursor) -> ShapeCommand? {
    guard let end = endPoint(&cursor) else { return nil }
    guard cursor.consumeKeyword("with") else { return .smooth(end: end, control: nil) }
    return controlPoint(&cursor, of: end).map { .smooth(end: end, control: $0) }
  }

  /// `<control-point> = [ <position> | <relative-control-point> ]` after
  /// `to`, and `<relative-control-point>` alone after `by`.
  private func controlPoint(_ cursor: inout ValueCursor, of end: ShapeEndPoint)
    -> ShapeControlPoint?
  {
    let anchor = end.isRelative ? ShapeControlPoint.Anchor.start : .origin
    if let relative = cursor.attempt({ relativeControlPoint(&$0, anchor: anchor) }) {
      return relative
    }
    guard !end.isRelative else { return nil }
    return lengths.position(&cursor).map { ShapeControlPoint($0, from: .origin) }
  }

  /// `<coordinate-pair> [ from [ start | end | origin ] ]?`, from `anchor`
  /// when it does not say.
  private func relativeControlPoint(
    _ cursor: inout ValueCursor, anchor: ShapeControlPoint.Anchor
  ) -> ShapeControlPoint? {
    guard let point = lengths.coordinatePair(&cursor) else { return nil }
    guard cursor.consumeKeyword("from") else { return ShapeControlPoint(point, from: anchor) }
    return cursor.consumeKeyword().flatMap(ShapeControlPoint.Anchor.init)
      .map { ShapeControlPoint(point, from: $0) }
  }

  /// `arc <command-end-point> [ [ of <length-percentage>{1,2} ] && <arc-sweep>?
  /// && <arc-size>? && [ rotate <angle> ]? ]`.
  private func arc(_ cursor: inout ValueCursor) -> ShapeCommand? {
    guard let end = endPoint(&cursor) else { return nil }
    var radii: ShapeArcEllipse?
    var isClockwise: Bool?
    var isLarge: Bool?
    var rotation: Double?
    while let keyword = cursor.nextKeyword {
      _ = cursor.consume()
      switch keyword {
      case "ccw" where isClockwise == nil: isClockwise = false
      case "cw" where isClockwise == nil: isClockwise = true
      case "large" where isLarge == nil: isLarge = true
      case "small" where isLarge == nil: isLarge = false
      case "of" where radii == nil:
        guard let horizontal = lengths.lengthPercentage(&cursor) else { return nil }
        radii = ShapeArcEllipse(
          horizontalRadius: horizontal, verticalRadius: lengths.lengthPercentage(&cursor))
      case "rotate" where rotation == nil:
        guard let angle = cursor.consumeAngle() else { return nil }
        rotation = angle
      default: return nil
      }
    }
    guard var ellipse = radii else { return nil }
    ellipse.isClockwise = isClockwise ?? false
    ellipse.isLarge = isLarge ?? false
    ellipse.rotation = rotation ?? 0
    return .arc(end: end, ellipse: ellipse)
  }
}
