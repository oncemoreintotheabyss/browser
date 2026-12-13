/// Which tab layouts the layout switcher shows, like pagination: the current
/// layout between back and forward arrows, with as many neighbors on each
/// side as the drawer has room for.
///
///     < current >
///     < -1 current +1 >
///     < -2 -1 current +1 +2 >
struct LayoutPagination {
  /// The layouts to switch between, in order.
  let layouts: [TabsLayout]

  /// The layout in use.
  let current: TabsLayout

  /// Where the current layout is among ``layouts``; the first when it is not
  /// one of them.
  private var index: Int {
    layouts.firstIndex(of: current) ?? 0
  }

  /// The layouts shown with `radius` neighbors a side: centered on the
  /// current one, slid inward at either end so the row keeps its length.
  func shown(radius: Int) -> [TabsLayout] {
    let count = min(2 * radius + 1, layouts.count)
    let start = min(max(index - radius, 0), layouts.count - count)
    return Array(layouts[start..<(start + count)])
  }

  /// The layout `offset` places along, or `nil` past either end.
  func layout(steppedBy offset: Int) -> TabsLayout? {
    let target = index + offset
    return layouts.indices.contains(target) ? layouts[target] : nil
  }
}
