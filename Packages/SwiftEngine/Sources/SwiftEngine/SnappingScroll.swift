import SwiftUI

/// Ends a drag or a fling of the page's scroll view at one of its snap positions, when it has
/// any.
struct SnappingScroll: ScrollTargetBehavior {
  /// The shown page's snapping, in page units.
  let snapping: PageSnapping?
  let zoom: Double

  func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
    guard let snapping else { return }
    let rest = snapping.rest(
      from: context.originalTarget.rect.minY / zoom, to: target.rect.minY / zoom, intent: .swipe)
    target.rect.origin.y = rest * zoom
  }
}
