import StyleOutput

/// Floats met while the margins above them are still collapsing with their
/// container's top margin, waiting to be placed where those margins end.
///
/// A float goes, at the highest, at the top of its containing block. When
/// the container's top margin collapses with margins inside it, where that
/// top is is not known until something settles it: in
/// `<body><div style="float: left"></div><p>`, the body's top margin
/// collapses with the paragraph's, and the float goes at the top of the
/// body, wherever that ends up. So such a float is queued, and placed when
/// the next thing that margins cannot collapse through settles where it
/// is: a block with a top border or padding, a line box, a box that
/// establishes a block formatting context, or clearance. A float met once
/// something in its container has settled goes right away, below the
/// margins gathered so far. CSS 2 leaves this open (its rules only say how
/// high a float may go); this is what browsers do, and what the
/// web-platform-tests `clear-clearance-calculation` and
/// `adjoining-float-before-clearance` show.
struct FloatQueue: Sendable {
  private(set) var floats: [FloatToPlace] = []

  var isEmpty: Bool { floats.isEmpty }

  mutating func append(_ float: FloatToPlace) {
    floats.append(float)
  }

  /// Whether a box with `clear` would clear one of the queued floats.
  func containsFloat(clearedBy clear: Clear) -> Bool {
    floats.contains { clear.clears($0.side) }
  }
}

extension FloatContext {
  /// Places every queued float, in order, no higher than `top`.
  mutating func placeQueued(at top: Double) {
    let queued = queue.floats
    queue = FloatQueue()
    for float in queued {
      _ = place(float, minimumTop: top)
    }
  }
}
