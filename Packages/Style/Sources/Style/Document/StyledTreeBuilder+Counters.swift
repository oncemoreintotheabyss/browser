import DOM
import StyleOutput

extension StyledTreeBuilder {
  /// The counters of an element or pseudo-element whose parent is
  /// `parent`: inherited, then changed by its counter properties in CSS
  /// Lists 3, section 4's order: `counter-reset`, `counter-increment`
  /// (with the implicit `list-item` increment of section 4.6), then
  /// `counter-set`. An element that generates no box changes nothing
  /// (section 4.5).
  mutating func elementCounters(
    _ computed: ComputedElement, of element: NodeID, parent: StyledNodeID?
  ) -> ElementCounters {
    var counters = ElementCounters(
      set: counterScopes.inherited(parent: parent?.index),
      creator: counterScopes.newCreator(),
      parent: parent?.index)
    let isListItem: Bool
    switch computed.style.display {
    case .none: return counters
    case .box(_, _, let listItem): isListItem = listItem
    default: isListItem = false
    }
    let style = computed.style
    guard
      isListItem || !style.counterReset.isEmpty || !style.counterIncrement.isEmpty
        || !style.counterSet.isEmpty
    else { return counters }
    for change in Self.lastOfEachName(style.counterReset) {
      let value =
        change.value ?? (change.isReversed ? reversedStart(change.name, of: element) : 0)
      counters.set.instantiate(
        change.name, value: value, isReversed: change.isReversed, creator: counters.creator,
        creatorParent: counters.parent)
    }
    let boundary = styleContainment.counterBoundary
    var increments = style.counterIncrement
    if isListItem, !increments.contains(where: { $0.name == "list-item" }) {
      counters.makeChangeable("list-item", boundary: boundary)
      let isReversed = counters.set.innermost("list-item")?.isReversed == true
      increments.append(CounterChange(name: "list-item", value: isReversed ? -1 : 1))
    }
    for change in increments {
      counters.makeChangeable(change.name, boundary: boundary)
      _ = counters.set.update(change.name) { $0 = Self.clamped($0, plus: change.value ?? 1) }
    }
    for change in Self.lastOfEachName(style.counterSet) {
      counters.makeChangeable(change.name, boundary: boundary)
      _ = counters.set.update(change.name) { $0 = Self.clamped(change.value ?? 0, plus: 0) }
    }
    return counters
  }

  /// Starts scoping counters and quotes to an element's subtree, its
  /// pseudo-elements included, when it contains style (CSS Containment 2,
  /// section 3.4).
  mutating func enterStyleContainment(
    _ computed: ComputedElement, node: StyledNodeID, creator: Int
  ) {
    guard StyleContainment.applies(to: computed.style) else { return }
    styleContainment.enter(node: node.index, creator: creator, quoteDepth: quoteDepth)
  }

  /// "If multiple instances of the same counter-name occur in the property
  /// value, only the last one is honored" (sections 4.1 and 4.2).
  private static func lastOfEachName(_ changes: [CounterChange]) -> [CounterChange] {
    var seen = Set<String>()
    var result: [CounterChange] = []
    for change in changes.reversed() where seen.insert(change.name).inserted {
      result.append(change)
    }
    return result.reversed()
  }

  /// Counter values are kept within `Int32`, the limit section 4 allows a
  /// UA to clamp to.
  private static func clamped(_ value: Int, plus change: Int) -> Int {
    let sum = value.addingReportingOverflow(change)
    let total = sum.overflow ? (change > 0 ? Int.max : Int.min) : sum.partialValue
    return min(max(total, Int(Int32.min)), Int(Int32.max))
  }

  /// The starting value of a reversed counter given none (section 4.4.2's
  /// algorithm), for `list-item` on an HTML list: the list's own `li`
  /// elements, each incrementing by -1, until one with a `value` sets it.
  /// Other reversed counters start at 0: which elements increment them is
  /// only known once they are styled.
  private func reversedStart(_ name: String, of element: NodeID) -> Int {
    guard name == "list-item" else { return 0 }
    let dom = matcher.tree.tree
    var number = 0
    var isIncremented = false
    for item in PresentationalHints.listItems(of: element, in: dom) {
      isIncremented = true
      if let value = PresentationalHints.value(of: item, in: dom) {
        number += 1 + value
        return number
      }
      number += 1
    }
    return number + (isIncremented ? 1 : 0)
  }
}
