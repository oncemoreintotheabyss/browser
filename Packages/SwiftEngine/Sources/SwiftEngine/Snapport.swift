import StyleOutput

/// The part of the viewport that is the best place for what the reader looks at: the viewport
/// less the root element's `scroll-padding`. CSS Scroll Snap calls it the scrollport's optimal
/// viewing region.
///
/// https://drafts.csswg.org/css-scroll-snap-1/#optimal-viewing-region
struct Snapport: Equatable, Sendable {
  /// Its edges, from the viewport's top.
  let top: Double
  let bottom: Double

  var height: Double { bottom - top }

  init(root: ComputedStyle, viewportHeight: Double) {
    let resolved = { (padding: LengthPercentageOrAuto) in
      padding.lengthPercentage?.resolved(against: viewportHeight) ?? 0
    }
    top = resolved(root.scrollPaddingTop)
    bottom = viewportHeight - resolved(root.scrollPaddingBottom)
  }
}
