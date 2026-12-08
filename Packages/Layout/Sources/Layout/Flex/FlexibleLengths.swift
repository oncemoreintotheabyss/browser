/// Resolving flexible lengths: the main sizes of one line's items, grown or
/// shrunk to fill it.
///
/// [CSS Flexible Box Layout 1, section 9.7](https://drafts.csswg.org/css-flexbox-1/#resolve-flexible-lengths)
struct FlexibleLengths {
  let line: FlexLine
  let axes: FlexAxes
  /// The line's main space less the gaps between its items.
  let available: Double
  /// Whether the line grows (step 1), else shrinks.
  var isGrowing = false
  /// Step 3's initial free space.
  var initialFreeSpace = 0.0

  /// Sets each item's `targetMainSize` on `line`. With no definite main
  /// space the items keep their hypothetical main sizes: the container's
  /// main size comes from them.
  static func resolve(
    _ line: inout FlexLine, in items: inout [FlexItem], axes: FlexAxes, space: Double?, gap: Double
  ) {
    for index in line.items {
      items[index].targetMainSize = items[index].hypotheticalMainSize
      items[index].isFrozen = false
    }
    guard let space else { return }
    var lengths = Self(
      line: line, axes: axes, available: space - gap * Double(max(0, line.items.count - 1)))
    lengths.resolve(&items)
  }

  private mutating func resolve(_ items: inout [FlexItem]) {
    // Step 1: grow when the outer hypothetical sizes leave room, else shrink.
    let hypothetical = line.items.reduce(0.0) {
      $0 + items[$1].outerMain(items[$1].hypotheticalMainSize, axes)
    }
    isGrowing = hypothetical < available
    // Step 2: freeze what cannot flex the way the line does.
    for index in line.items {
      let item = items[index]
      if factor(of: item) == 0 || (isGrowing && item.flexBaseSize > item.hypotheticalMainSize)
        || (!isGrowing && item.flexBaseSize < item.hypotheticalMainSize)
      {
        items[index].isFrozen = true
      }
    }
    // Step 3, then step 4 until every item is frozen.
    initialFreeSpace = freeSpace(items)
    while line.items.contains(where: { !items[$0].isFrozen }) {
      distribute(&items)
      freezeViolations(&items)
    }
  }

  private func factor(of item: FlexItem) -> Double {
    isGrowing ? item.box.style.flexGrow : item.box.style.flexShrink
  }

  /// The free space left by frozen items at their target sizes and the
  /// others at their flex base sizes.
  private func freeSpace(_ items: [FlexItem]) -> Double {
    available
      - line.items.reduce(0.0) {
        let item = items[$1]
        return $0 + item.outerMain(item.isFrozen ? item.targetMainSize : item.flexBaseSize, axes)
      }
  }

  /// Step 4, b and c: gives the unfrozen items their share of the
  /// remaining free space, by flex factor, or by scaled shrink factor.
  private func distribute(_ items: inout [FlexItem]) {
    let unfrozen = line.items.filter { !items[$0].isFrozen }
    var remaining = freeSpace(items)
    let factors = unfrozen.map { factor(of: items[$0]) }
    let sum = factors.reduce(0, +)
    if sum < 1, abs(initialFreeSpace * sum) < abs(remaining) {
      remaining = initialFreeSpace * sum
    }
    if isGrowing {
      for (index, factor) in zip(unfrozen, factors) where sum > 0 {
        items[index].targetMainSize = items[index].flexBaseSize + remaining * factor / sum
      }
      return
    }
    let scaled = zip(unfrozen, factors).map { items[$0.0].flexBaseSize * $0.1 }
    let scaledSum = scaled.reduce(0, +)
    for (index, share) in zip(unfrozen, scaled) {
      let ratio = scaledSum > 0 ? share / scaledSum : 0
      items[index].targetMainSize = items[index].flexBaseSize - abs(remaining) * ratio
    }
  }

  /// Step 4, d and e: clamps each unfrozen item to its limits, then
  /// freezes the items that broke the limit the total violation points
  /// to, or all of them when it is zero.
  private func freezeViolations(_ items: inout [FlexItem]) {
    var total = 0.0
    var violations: [Int: Double] = [:]
    for index in line.items where !items[index].isFrozen {
      let unclamped = items[index].targetMainSize
      let clamped = max(0, items[index].clamped(unclamped))
      items[index].targetMainSize = clamped
      violations[index] = clamped - unclamped
      total += clamped - unclamped
    }
    for (index, violation) in violations
    where total == 0 || (total > 0 && violation > 0) || (total < 0 && violation < 0) {
      items[index].isFrozen = true
    }
  }
}
