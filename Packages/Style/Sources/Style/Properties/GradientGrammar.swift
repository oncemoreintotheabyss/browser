import CSSParser
import StyleOutput

/// The gradient functions: `linear-gradient()`, `radial-gradient()`,
/// `conic-gradient()`, and their `repeating-` forms.
///
/// [CSS Images 3, section 3](https://drafts.csswg.org/css-images-3/#gradients)
/// and [CSS Images 4, section 3.3](https://drafts.csswg.org/css-images-4/#conic-gradients).
/// A color stop with two positions is two stops. Interpolation hints are
/// matched and dropped; color interpolation methods (`in oklab`) are not
/// supported, so a gradient with one does not match.
enum GradientGrammar {
  static func gradient(_ function: CSSFunction) -> SpecifiedGradient? {
    let name = function.name.lowercased()
    let isRepeating = name.hasPrefix("repeating-")
    let kind = isRepeating ? String(name.dropFirst("repeating-".count)) : name
    var cursor = ValueCursor(function.value)
    let gradient: SpecifiedGradient?
    switch kind {
    case "conic-gradient": gradient = conic(&cursor, isRepeating: isRepeating)
    case "linear-gradient": gradient = linear(&cursor, isRepeating: isRepeating)
    case "radial-gradient": gradient = radial(&cursor, isRepeating: isRepeating)
    default: return nil
    }
    return cursor.isAtEnd ? gradient : nil
  }

  /// `[ <angle> | to <side-or-corner> ]? , <color-stop-list>`.
  private static func linear(_ cursor: inout ValueCursor, isRepeating: Bool) -> SpecifiedGradient? {
    var direction = GradientDirection.toBottom
    if let degrees = cursor.consumeAngle() {
      direction = .angle(degrees: degrees)
      guard cursor.consumeComma() else { return nil }
    } else if cursor.consumeKeyword("to") {
      guard let toward = sideOrCorner(&cursor), cursor.consumeComma() else { return nil }
      direction = toward
    }
    guard let stops = colorStops(&cursor) else { return nil }
    return .linear(direction: direction, stops: stops, isRepeating: isRepeating)
  }

  /// `<side-or-corner> = [ left | right ] || [ top | bottom ]`. A single
  /// side is the angle that side means.
  private static func sideOrCorner(_ cursor: inout ValueCursor) -> GradientDirection? {
    var horizontal: GradientDirection.HorizontalSide?
    var vertical: GradientDirection.VerticalSide?
    while let keyword = cursor.nextKeyword {
      if horizontal == nil, let side = GradientDirection.HorizontalSide(rawValue: keyword) {
        horizontal = side
      } else if vertical == nil, let side = GradientDirection.VerticalSide(rawValue: keyword) {
        vertical = side
      } else {
        break
      }
      _ = cursor.consume()
    }
    switch (horizontal, vertical) {
    case (nil, nil): return nil
    case (.left?, nil): return .angle(degrees: 270)
    case (.right?, nil): return .angle(degrees: 90)
    case (nil, .top?): return .angle(degrees: 0)
    case (nil, .bottom?): return .angle(degrees: 180)
    default: return .toward(horizontal: horizontal, vertical: vertical)
    }
  }

  /// `[ <radial-shape> || <radial-size> ]? [ at <position> ]? ,
  /// <color-stop-list>`.
  private static func radial(_ cursor: inout ValueCursor, isRepeating: Bool) -> SpecifiedGradient? {
    var shape: RadialGradient.Shape?
    var size: SpecifiedRadial.Size?
    while shape == nil || size == nil {
      if shape == nil, let keyword = cursor.nextKeyword,
        let value = RadialGradient.Shape(rawValue: keyword)
      {
        _ = cursor.consume()
        shape = value
      } else if size == nil, let value = cursor.attempt(radialSize) {
        size = value
      } else {
        break
      }
    }
    let position = at(&cursor)
    if shape != nil || size != nil || position != nil {
      guard cursor.consumeComma() else { return nil }
    }
    guard let resolved = shapeAndSize(shape, size), let stops = colorStops(&cursor) else {
      return nil
    }
    return .radial(
      SpecifiedRadial(
        shape: resolved.shape, size: resolved.size, position: position ?? .center, stops: stops,
        isRepeating: isRepeating))
  }

  /// CSS Images 3, section 3.2: with neither, an ellipse to the farthest
  /// corner; a shape alone is sized to the farthest corner; one length is a
  /// circle's radius, which may not be a percentage; two are an ellipse's
  /// radii. A circle with two radii or an ellipse with one does not match.
  private static func shapeAndSize(
    _ shape: RadialGradient.Shape?,
    _ size: SpecifiedRadial.Size?
  ) -> (shape: RadialGradient.Shape, size: SpecifiedRadial.Size)? {
    switch (shape, size) {
    case (nil, nil): return (.ellipse, .extent(.farthestCorner))
    case (let shape?, nil): return (shape, .extent(.farthestCorner))
    case (_, .extent(let extent)?): return (shape ?? .ellipse, .extent(extent))
    case (nil, .radius(let length)?), (.circle?, .radius(let length)?):
      return length.percentage == nil ? (.circle, .radius(length)) : nil
    case (nil, .radii(let horizontal, let vertical)?),
      (.ellipse?, .radii(let horizontal, let vertical)?):
      return (.ellipse, .radii(horizontal, vertical))
    default: return nil
    }
  }

  private static func radialSize(_ cursor: inout ValueCursor) -> SpecifiedRadial.Size? {
    if let keyword = cursor.nextKeyword {
      let extent: RadialGradient.Size? =
        switch keyword {
        case "closest-corner": .closestCorner
        case "closest-side": .closestSide
        case "farthest-corner": .farthestCorner
        case "farthest-side": .farthestSide
        default: nil
        }
      guard let extent else { return nil }
      _ = cursor.consume()
      return .extent(extent)
    }
    guard let first = cursor.consumeLength(allowsPercentage: true, range: .nonNegative) else {
      return nil
    }
    guard let second = cursor.consumeLength(allowsPercentage: true, range: .nonNegative) else {
      return .radius(first)
    }
    return .radii(first, second)
  }

  /// `[ from <angle> ]? [ at <position> ]? , <angular-color-stop-list>`.
  private static func conic(_ cursor: inout ValueCursor, isRepeating: Bool) -> SpecifiedGradient? {
    var from = 0.0
    var hasPrelude = false
    if cursor.consumeKeyword("from") {
      guard let degrees = cursor.consumeAngle() else { return nil }
      from = degrees
      hasPrelude = true
    }
    let position = at(&cursor)
    if hasPrelude || position != nil {
      guard cursor.consumeComma() else { return nil }
    }
    guard let stops = angularStops(&cursor) else { return nil }
    return .conic(
      from: from, position: position ?? .center, stops: stops, isRepeating: isRepeating)
  }

  /// `at <position>`, or nil when there is no `at`.
  private static func at(_ cursor: inout ValueCursor) -> SpecifiedPosition? {
    guard cursor.consumeKeyword("at"),
      case .position(let horizontal, let vertical)? = BackgroundGrammar.gradientPosition(&cursor)
    else { return nil }
    return SpecifiedPosition(horizontal: horizontal, vertical: vertical)
  }

  /// `<color-stop-list>`: one or more stops (CSS Images 4, section 3.5; one is a solid color),
  /// each `<color> <length-percentage>{0,2}`, with optional hints between them.
  private static func colorStops(_ cursor: inout ValueCursor) -> [SpecifiedColorStop]? {
    var stops: [SpecifiedColorStop] = []
    while true {
      // A hint takes its comma with it; a stop must follow.
      if !stops.isEmpty, cursor.attempt(hint) != nil { continue }
      guard let color = cursor.consumeColor() else { return nil }
      var positions: [SpecifiedLength] = []
      while positions.count < 2, let length = cursor.consumeLength(allowsPercentage: true) {
        positions.append(length)
      }
      if positions.isEmpty {
        stops.append(SpecifiedColorStop(color: color, position: nil))
      }
      for position in positions {
        stops.append(SpecifiedColorStop(color: color, position: position))
      }
      guard cursor.consumeComma() else { break }
    }
    return stops
  }

  /// An interpolation hint: a lone `<length-percentage>` followed by a
  /// comma.
  private static func hint(_ cursor: inout ValueCursor) -> Bool? {
    guard cursor.consumeLength(allowsPercentage: true) != nil, cursor.consumeComma() else {
      return nil
    }
    return true
  }

  /// `<angular-color-stop-list>`: positions are `<angle>` or
  /// `<percentage>` (or `0`), kept in turns.
  private static func angularStops(_ cursor: inout ValueCursor) -> [ConicGradient.Stop]? {
    var stops: [ConicGradient.Stop] = []
    while true {
      if !stops.isEmpty, cursor.attempt(angularHint) != nil { continue }
      guard let color = cursor.consumeColor() else { return nil }
      var positions: [Double] = []
      while positions.count < 2, let turns = angleOrPercentage(&cursor) {
        positions.append(turns)
      }
      if positions.isEmpty {
        stops.append(ConicGradient.Stop(color: color))
      }
      for turns in positions {
        stops.append(ConicGradient.Stop(color: color, turns: turns))
      }
      guard cursor.consumeComma() else { break }
    }
    return stops
  }

  private static func angularHint(_ cursor: inout ValueCursor) -> Bool? {
    guard angleOrPercentage(&cursor) != nil, cursor.consumeComma() else { return nil }
    return true
  }

  private static func angleOrPercentage(_ cursor: inout ValueCursor) -> Double? {
    if let degrees = cursor.consumeAngle() { return degrees / 360 }
    if let percent = cursor.consumePercentage() { return percent / 100 }
    return cursor.attempt { $0.consumeNumber() == 0 ? 0.0 : nil }
  }
}
