import StyleOutput

/// Counters as the tree walk meets elements and pseudo-elements in tree
/// order: CSS Lists 3, section 4.4, "Creating and Inheriting Counters".
struct CounterScopes {
  /// One counter of a CSS counters set.
  struct Counter: Hashable {
    var name: String
    /// Which element or pseudo-element instantiated it.
    var creator: Int
    /// The creator's parent, to tell a previous sibling's counter.
    var creatorParent: Int?
    var isReversed: Bool
    var value: Int
  }

  /// A CSS counters set: the latest counter of a name is the innermost.
  typealias CounterSet = [Counter]

  /// The set of the element just before in tree order.
  private var lastInTreeOrder: CounterSet = []
  /// For each parent, the set of its last child so far: the next child's
  /// preceding sibling.
  private var lastChild: [Int: CounterSet] = [:]
  /// The sets of elements whose children are still to come.
  private var own: [Int: CounterSet] = [:]
  private var creators = 0

  /// A new identity for an element or pseudo-element that may create
  /// counters.
  mutating func newCreator() -> Int {
    creators += 1
    return creators
  }

  /// "Inherit counters" into an element whose parent is `parent` (nil for
  /// the root, which inherits nothing).
  func inherited(parent: Int?) -> CounterSet {
    guard let parent else { return [] }
    let counterSource = lastChild[parent] ?? own[parent] ?? []
    guard !counterSource.isEmpty else { return [] }
    return lastInTreeOrder.filter { counter in
      counterSource.contains { $0.name == counter.name && $0.creator == counter.creator }
    }
  }

  /// Records an element's final set: what its children, its next sibling,
  /// and the next element in tree order start from.
  mutating func record(_ counters: CounterSet, node: Int, parent: Int?, hasChildren: Bool) {
    lastInTreeOrder = counters
    if let parent {
      lastChild[parent] = counters.isEmpty ? nil : counters
    }
    if hasChildren, !counters.isEmpty { own[node] = counters }
  }

  /// Forgets what only an element's children needed, once they are done.
  mutating func finish(node: Int) {
    own[node] = nil
    lastChild[node] = nil
  }
}

extension CounterScopes.CounterSet {
  /// "Instantiate a counter" (section 4.4.2): a counter of the same name
  /// that the element or a previous sibling created is replaced; one from
  /// an ancestor is nested.
  mutating func instantiate(
    _ name: String, value: Int, isReversed: Bool, creator: Int, creatorParent: Int?
  ) {
    if let index = lastIndex(where: { $0.name == name }),
      self[index].creator == creator || self[index].creatorParent == creatorParent
    {
      remove(at: index)
    }
    append(
      CounterScopes.Counter(
        name: name, creator: creator, creatorParent: creatorParent, isReversed: isReversed,
        value: value))
  }

  /// The innermost counter of `name`.
  func innermost(_ name: String) -> CounterScopes.Counter? {
    last { $0.name == name }
  }

  /// Changes the innermost counter of `name`; false when there is none.
  mutating func update(_ name: String, _ change: (inout Int) -> Void) -> Bool {
    guard let index = lastIndex(where: { $0.name == name }) else { return false }
    change(&self[index].value)
    return true
  }
}
