import DisplayList
import StyleOutput

/// Floats whose fragments were put somewhere before the floats were placed.
///
/// A float queued at the top of a box whose margins collapse through it is
/// still waiting when that box is done (see ``FloatQueue``), and the box's
/// fragment, the float's among its children, is finished then. So the
/// float's fragment goes where the float would go with nothing in its way,
/// and the float context notes that. Once the float is placed, the block
/// flow that holds the box moves the fragment by the difference. Fragments
/// are relative to their parents, so moving one moves nothing else.
extension BlockFlow {
  /// Moves the fragments of floats that were placed since their fragments
  /// were put down, among the children placed so far.
  mutating func moveSettledFloats(context: inout FloatContext) {
    for (node, provisional) in context.provisional {
      guard let placed = context.placements[node] else { continue }
      let offset = Point(x: placed.x - provisional.x, y: placed.y - provisional.y)
      if fragments.moveFloat(node, by: offset) {
        context.provisional[node] = nil
      }
    }
  }
}

extension [Fragment] {
  /// Moves the block fragment of `node`, wherever it is among these and
  /// their descendants, by `offset`. Answers whether it was found.
  mutating func moveFloat(_ node: StyledNodeID, by offset: Point) -> Bool {
    for index in indices {
      guard case .box(var box) = self[index] else { continue }
      if box.node == node, box.kind == .block {
        box.borderBox.origin.x += offset.x
        box.borderBox.origin.y += offset.y
        self[index] = .box(box)
        return true
      }
      if box.children.moveFloat(node, by: offset) {
        self[index] = .box(box)
        return true
      }
    }
    return false
  }
}
