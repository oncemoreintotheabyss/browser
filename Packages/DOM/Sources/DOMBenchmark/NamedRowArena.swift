import DOM
import Infra

/// The row arena with the element data `DOMTree` keeps: names as strings and
/// attributes as ``Attribute`` values, stored as `Storage` says. Comparing two
/// of these isolates what the attribute storage costs.
struct NamedRowArena<Storage: AttributeStorage>: Candidate {
  struct Row {
    var parent = none
    var firstChild = none
    var lastChild = none
    var previousSibling = none
    var nextSibling = none
    var payload: UInt32
    var isElement: Bool
  }

  static var title: String { Storage.title }
  static var bytesPerNode: Int { MemoryLayout<Row>.stride }

  private static var names: [String] { (0..<Workload.nameCount).map { "name\($0)" } }
  private static var classNames: [String] { (0..<Workload.classNameCount).map { "class\($0)" } }

  private var rows: ContiguousArray<Row> = [Row(payload: 0, isElement: false)]
  private var storage = Storage()
  private var characterData: ContiguousArray<String> = []

  mutating func build(_ workload: Workload) {
    let names = Self.names
    let classNames = Self.classNames
    var current: UInt32 = 0
    for step in workload.steps {
      switch step {
      case .close:
        current = rows[Int(current)].parent
      case .open(let name, let className):
        let record = storage.addElement(localName: names[Int(name)], namespace: .htmlNamespace)
        let classAttribute = Attribute(localName: "class", value: classNames[Int(className)])
        storage.append(classAttribute, toElementAt: record)
        let node = create(Row(payload: record, isElement: true))
        append(node, to: current)
        current = node
      case .text:
        characterData.append("text")
        let node = create(Row(payload: UInt32(characterData.count - 1), isElement: false))
        append(node, to: current)
      }
    }
  }

  func countElements(named name: UInt32) -> Int {
    guard name != textName else { return 0 }
    let wanted = Self.names[Int(name)]
    var count = 0
    var node = following(0)
    while node != none {
      let row = rows[Int(node)]
      if row.isElement, storage.localName(ofElementAt: row.payload) == wanted { count += 1 }
      node = following(node)
    }
    return count
  }

  func countElements(withClassName className: UInt32) -> Int {
    let wanted = Self.classNames[Int(className)]
    var count = 0
    var node = following(0)
    while node != none {
      let row = rows[Int(node)]
      if row.isElement, storage.value(ofAttribute: "class", ofElementAt: row.payload) == wanted {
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
    let wanted = Self.names[Int(name)]
    var matches: [UInt32] = []
    var node = following(0)
    while node != none {
      let row = rows[Int(node)]
      let isMatch =
        row.isElement && storage.localName(ofElementAt: row.payload) == wanted
        && row.firstChild != none && row.firstChild != row.lastChild
      if isMatch { matches.append(node) }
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
