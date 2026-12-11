import DOM

/// An element the view is anchored to while the page is drawn again: the element, and how far
/// below the view's top it started (negative when it started above).
struct ScrollAnchor: Equatable, Sendable {
  let node: NodeID
  let offset: Double
}
