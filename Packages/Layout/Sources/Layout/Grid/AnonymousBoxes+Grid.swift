extension AnonymousBoxes {
  /// A grid container's children as grid items, as a flex container's are
  /// flex items (CSS Grid Layout 2, section 6: "Each in-flow child of a
  /// grid container becomes a grid item, and each child text run is
  /// wrapped in an anonymous block container grid item").
  static func wrappingGridItems(in container: Box) -> Box {
    var result = wrappingFlexItems(in: container)
    result.children = result.children.map { child in
      var item = child
      if item.isFlexItem {
        item.isFlexItem = false
        item.isGridItem = true
      }
      return item
    }
    return result
  }
}
