/// Candidate (b1): an arena of rows. Every node is one fixed-size row in a single
/// contiguous array, links are 32-bit row numbers, and data that only some node
/// kinds have lives in side arrays that the row points into.
struct RowArena: Candidate {
  struct Row {
    var parent = none
    var firstChild = none
    var lastChild = none
    var previousSibling = none
    var nextSibling = none
    var name: UInt32
    var payload: UInt32
  }

  static let title = "arena, one array of rows, 32-bit links"
  static let bytesPerNode = MemoryLayout<Row>.stride

  private var rows: ContiguousArray<Row> = [Row(name: textName, payload: 0)]
  private var classNames: ContiguousArray<UInt32> = []
  private var characterData: ContiguousArray<String> = []

  mutating func build(_ workload: Workload) {
    var current: UInt32 = 0
    for step in workload.steps {
      switch step {
      case .close:
        current = rows[Int(current)].parent
      case .open(let name, let className):
        classNames.append(className)
        let node = create(Row(name: name, payload: UInt32(classNames.count - 1)))
        append(node, to: current)
        current = node
      case .text:
        characterData.append("text")
        let node = create(Row(name: textName, payload: UInt32(characterData.count - 1)))
        append(node, to: current)
      }
    }
  }

  func countElements(named name: UInt32) -> Int {
    var count = 0
    var node = following(0)
    while node != none {
      if rows[Int(node)].name == name { count += 1 }
      node = following(node)
    }
    return count
  }

  func countElements(withClassName className: UInt32) -> Int {
    var count = 0
    var node = following(0)
    while node != none {
      let row = rows[Int(node)]
      if row.name != textName, classNames[Int(row.payload)] == className { count += 1 }
      node = following(node)
    }
    return count
  }

  func sumOfDepths() -> Int {
    var sum = 0
    var node = following(0)
    while node != none {
      var ancestor = rows[Int(node)].parent
      while ancestor != none {
        sum += 1
        ancestor = rows[Int(ancestor)].parent
      }
      node = following(node)
    }
    return sum
  }

  mutating func rotateChildren(ofElementsNamed name: UInt32) -> Int {
    var matches: [UInt32] = []
    var node = following(0)
    while node != none {
      let row = rows[Int(node)]
      if row.name == name, row.firstChild != none, row.firstChild != row.lastChild {
        matches.append(node)
      }
      node = following(node)
    }
    for parent in matches {
      let first = rows[Int(parent)].firstChild
      let second = rows[Int(first)].nextSibling
      rows[Int(second)].previousSibling = none
      rows[Int(parent)].firstChild = second
      rows[Int(first)].nextSibling = none
      append(first, to: parent)
    }
    return matches.count
  }

  private mutating func create(_ row: Row) -> UInt32 {
    rows.append(row)
    return UInt32(rows.count - 1)
  }

  private mutating func append(_ node: UInt32, to parent: UInt32) {
    let last = rows[Int(parent)].lastChild
    rows[Int(node)].parent = parent
    rows[Int(node)].previousSibling = last
    if last == none {
      rows[Int(parent)].firstChild = node
    } else {
      rows[Int(last)].nextSibling = node
    }
    rows[Int(parent)].lastChild = node
  }

  /// The node after `node` in tree order, or `none` at the end of the tree.
  private func following(_ node: UInt32) -> UInt32 {
    let child = rows[Int(node)].firstChild
    if child != none { return child }
    var current = node
    while current != none {
      let sibling = rows[Int(current)].nextSibling
      if sibling != none { return sibling }
      current = rows[Int(current)].parent
    }
    return none
  }
}
