import StyleOutput

extension StyleComputer {
  /// `counter-increment`, `counter-reset`, and `counter-set`: "the keyword
  /// none or a list, each item an identifier paired with an integer" (CSS
  /// Lists 3, sections 4.1 and 4.2), so a value left out is filled in: 1
  /// for an increment, 0 for a reset or a set. A reversed reset left
  /// without one keeps it nil, for the list to decide.
  func computeCounters(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    guard case .counterChanges(let changes) = value else { return }
    switch property {
    case .counterIncrement:
      style.update(\.counterIncrement, to: Self.filled(changes, default: 1))
    case .counterReset:
      style.update(\.counterReset, to: Self.filled(changes, default: 0))
    case .counterSet:
      style.update(\.counterSet, to: Self.filled(changes, default: 0))
    default:
      break
    }
  }

  private static func filled(_ changes: [CounterChange], default value: Int) -> [CounterChange] {
    changes.map { change in
      guard change.value == nil, !change.isReversed else { return change }
      return CounterChange(name: change.name, value: value)
    }
  }
}
