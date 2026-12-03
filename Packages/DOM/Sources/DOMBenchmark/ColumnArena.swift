/// Candidate (b2): an arena of columns. The same 32-bit links as the row arena,
/// but each field is its own contiguous array, so a walk that reads two fields
/// only pulls those two arrays through the cache.
struct ColumnArena: Candidate {
  static let title = "arena, one array per field, 32-bit links"
  static let bytesPerNode = 7 * MemoryLayout<UInt32>.stride

  private var parents: ContiguousArray<UInt32> = [none]
  private var firstChildren: ContiguousArray<UInt32> = [none]
  private var lastChildren: ContiguousArray<UInt32> = [none]
  private var previousSiblings: ContiguousArray<UInt32> = [none]
  private var nextSiblings: ContiguousArray<UInt32> = [none]
  private var names: ContiguousArray<UInt32> = [textName]
  private var payloads: ContiguousArray<UInt32> = [0]
  private var classNames: ContiguousArray<UInt32> = []
  private var characterData: ContiguousArray<String> = []

  mutating func build(_ workload: Workload) {
    var current: UInt32 = 0
    for step in workload.steps {
      switch step {
      case .close:
        current = parents[Int(current)]
      case .open(let name, let className):
        classNames.append(className)
        let node = create(name: name, payload: UInt32(classNames.count - 1))
        append(node, to: current)
        current = node
      case .text:
        characterData.append("text")
        let node = create(name: textName, payload: UInt32(characterData.count - 1))
        append(node, to: current)
      }
    }
  }

  func countElements(named name: UInt32) -> Int {
    var count = 0
    var node = following(0)
    while node != none {
      if names[Int(node)] == name { count += 1 }
      node = following(node)
    }
    return count
  }

  func countElements(withClassName className: UInt32) -> Int {
    var count = 0
    var node = following(0)
    while node != none {
      if names[Int(node)] != textName, classNames[Int(payloads[Int(node)])] == className {
        count += 1
      }
      node = following(node)
    }
    return count
  }

  func sumOfDepths() -> Int {
    var sum = 0
    var node = following(0)
    while node != none {
      var ancestor = parents[Int(node)]
      while ancestor != none {
        sum += 1
        ancestor = parents[Int(ancestor)]
      }
      node = following(node)
    }
    return sum
  }

  mutating func rotateChildren(ofElementsNamed name: UInt32) -> Int {
    var matches: [UInt32] = []
    var node = following(0)
    while node != none {
      let first = firstChildren[Int(node)]
      if names[Int(node)] == name, first != none, first != lastChildren[Int(node)] {
        matches.append(node)
      }
      node = following(node)
    }
    for parent in matches {
      let first = firstChildren[Int(parent)]
      let second = nextSiblings[Int(first)]
      previousSiblings[Int(second)] = none
      firstChildren[Int(parent)] = second
      nextSiblings[Int(first)] = none
      append(first, to: parent)
    }
    return matches.count
  }

  private mutating func create(name: UInt32, payload: UInt32) -> UInt32 {
    parents.append(none)
    firstChildren.append(none)
    lastChildren.append(none)
    previousSiblings.append(none)
    nextSiblings.append(none)
    names.append(name)
    payloads.append(payload)
    return UInt32(parents.count - 1)
  }

  private mutating func append(_ node: UInt32, to parent: UInt32) {
    let last = lastChildren[Int(parent)]
    parents[Int(node)] = parent
    previousSiblings[Int(node)] = last
    if last == none {
      firstChildren[Int(parent)] = node
    } else {
      nextSiblings[Int(last)] = node
    }
    lastChildren[Int(parent)] = node
  }

  /// The node after `node` in tree order, or `none` at the end of the tree.
  private func following(_ node: UInt32) -> UInt32 {
    let child = firstChildren[Int(node)]
    if child != none { return child }
    var current = node
    while current != none {
      let sibling = nextSiblings[Int(current)]
      if sibling != none { return sibling }
      current = parents[Int(current)]
    }
    return none
  }
}
