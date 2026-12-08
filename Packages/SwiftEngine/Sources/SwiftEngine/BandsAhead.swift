/// Which bands to draw before they scroll into view: the next `count` in
/// the direction the page is scrolling, which is guessed from the band that
/// came into view before. Down at first, as a page is read.
struct BandsAhead {
  let count: Int
  private var lastShown: Int?

  init(count: Int) {
    self.count = count
  }

  /// The bands to draw ahead now that `band`, of `bandCount`, has come into
  /// view, nearest first.
  mutating func bands(afterShowing band: Int, of bandCount: Int) -> [Int] {
    let isScrollingUp = lastShown.map { band < $0 } ?? false
    lastShown = band
    let step = isScrollingUp ? -1 : 1
    return (1...max(1, count)).map { band + $0 * step }.filter { (0..<bandCount).contains($0) }
  }
}
