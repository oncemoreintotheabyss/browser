import DisplayList

/// Color stops with every position worked out, as fractions of the
/// gradient line, ray, or turn.
///
/// [CSS Images 3, section 3.5.3](https://drafts.csswg.org/css-images-3/#color-stop-fixup):
/// "If the first color stop does not have a position, set its position to
/// 0%. If the last color stop does not have a position, set its position
/// to 100%. If a color stop or transition hint has a position that is less
/// than the specified position of any color stop or transition hint before
/// it in the list, set its position to be equal to the largest specified
/// position of any color stop or transition hint before it. If any color
/// stop still does not have a position, then, for each run of adjacent
/// color stops without positions, set their positions so that they are
/// evenly spaced between the preceding and following color stops with
/// positions."
struct GradientStopList {
  var stops: [GradientStop]

  init(colors: [Color], positions: [Double?]) {
    var fixed = positions
    if !fixed.isEmpty {
      fixed[0] = fixed[0] ?? 0
      fixed[fixed.count - 1] = fixed[fixed.count - 1] ?? 1
    }
    var largest = -Double.infinity
    for index in fixed.indices {
      guard let position = fixed[index] else { continue }
      largest = max(largest, position)
      fixed[index] = largest
    }
    var index = 0
    while index < fixed.count {
      guard fixed[index] == nil else {
        index += 1
        continue
      }
      let before = fixed[index - 1] ?? 0
      let runEnd = fixed[index...].firstIndex { $0 != nil } ?? fixed.count - 1
      let after = fixed[runEnd] ?? before
      let count = Double(runEnd - index + 1)
      for step in index..<runEnd {
        fixed[step] = before + (after - before) * Double(step - index + 1) / count
      }
      index = runEnd
    }
    stops = zip(colors, fixed).map { GradientStop(offset: $1 ?? 0, color: $0) }
  }

  /// The first and last offsets.
  var range: (low: Double, high: Double) {
    (stops.first?.offset ?? 0, stops.last?.offset ?? 1)
  }

  /// A repeating gradient's stops, repeated end to end to cover `low` to
  /// `high` (CSS Images 3, section 3.4: "the color stops are repeated
  /// infinitely in both directions, with a distance between the first and
  /// last color stops"). At most `maximumRepeats` copies; a period of zero
  /// is the average color, which the last stop stands in for.
  func repeated(covering low: Double, _ high: Double, maximumRepeats: Int = 1000) -> Self {
    let (first, last) = range
    let period = last - first
    guard period > 0, let lastStop = stops.last else {
      var single = self
      single.stops = stops.last.map { [GradientStop(offset: low, color: $0.color)] } ?? []
      return single
    }
    let startCopy = Int(((low - first) / period).rounded(.down))
    let endCopy = min(Int(((high - first) / period).rounded(.up)), startCopy + maximumRepeats)
    var result = self
    result.stops = (startCopy..<endCopy).flatMap { copy in
      stops.map { GradientStop(offset: $0.offset + Double(copy) * period, color: $0.color) }
    }
    if result.stops.isEmpty { result.stops = [lastStop] }
    return result
  }

  /// The stops mapped from `low`…`high` onto 0…1.
  func normalized(from low: Double, to high: Double) -> [GradientStop] {
    let span = high - low
    return stops.map {
      GradientStop(offset: span > 0 ? ($0.offset - low) / span : 0, color: $0.color)
    }
  }
}
