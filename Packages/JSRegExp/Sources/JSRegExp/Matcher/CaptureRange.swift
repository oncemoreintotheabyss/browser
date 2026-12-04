extension JSRegExpNode {
  /// The numbers of the capturing groups inside this node, which are consecutive: parenIndex + 1
  /// through parenIndex + parenCount in RepeatMatcher (22.2.2.3.1). Nil if there are none.
  var captureRange: ClosedRange<Int>? {
    var lowest = Int.max
    var highest = Int.min
    visitCapturingGroups { index in
      lowest = min(lowest, index)
      highest = max(highest, index)
    }
    return lowest <= highest ? lowest...highest : nil
  }

  private func visitCapturingGroups(_ visit: (Int) -> Void) {
    switch self {
    case .disjunction(let nodes), .alternative(let nodes):
      for node in nodes { node.visitCapturingGroups(visit) }
    case .lookaround(_, let body), .quantified(let body, _), .group(_, let body):
      body.visitCapturingGroups(visit)
    case .capturingGroup(let group):
      visit(group.index)
      group.body.visitCapturingGroups(visit)
    case .assertion, .character, .dot, .characterClass, .classEscape, .backreference:
      break
    }
  }
}
