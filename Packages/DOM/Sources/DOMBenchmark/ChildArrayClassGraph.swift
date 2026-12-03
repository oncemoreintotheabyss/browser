import ObjectiveC

/// Candidate (a1): the idiomatic class graph. Every node is an object that owns an
/// array of its children and points weakly back at its parent.
struct ChildArrayClassGraph: Candidate {
  final class Node {
    let name: UInt32
    let className: UInt32
    let data: String
    weak var parent: Node?
    var children: [Node] = []

    init(name: UInt32, className: UInt32, data: String) {
      self.name = name
      self.className = className
      self.data = data
    }
  }

  static let title = "class graph, child arrays, weak parent"
  static let bytesPerNode = class_getInstanceSize(Node.self)

  private var root = Node(name: textName, className: 0, data: "")

  mutating func build(_ workload: Workload) {
    var current = root
    for step in workload.steps {
      switch step {
      case .close:
        current = current.parent ?? root
      case .open(let name, let className):
        let node = Node(name: name, className: className, data: "")
        node.parent = current
        current.children.append(node)
        current = node
      case .text:
        let node = Node(name: textName, className: 0, data: "text")
        node.parent = current
        current.children.append(node)
      }
    }
  }

  func countElements(named name: UInt32) -> Int {
    countElements(under: root) { $0.name == name }
  }

  func countElements(withClassName className: UInt32) -> Int {
    countElements(under: root) { $0.name != textName && $0.className == className }
  }

  func sumOfDepths() -> Int {
    var sum = 0
    forEachDescendant(of: root) { node in
      var ancestor = node.parent
      while let current = ancestor {
        sum += 1
        ancestor = current.parent
      }
    }
    return sum
  }

  mutating func rotateChildren(ofElementsNamed name: UInt32) -> Int {
    var matches: [Node] = []
    forEachDescendant(of: root) { node in
      if node.name == name, node.children.count > 1 { matches.append(node) }
    }
    for node in matches {
      let first = node.children.removeFirst()
      node.children.append(first)
    }
    return matches.count
  }

  private func countElements(under node: Node, where matches: (Node) -> Bool) -> Int {
    var count = 0
    forEachDescendant(of: node) { descendant in
      if matches(descendant) { count += 1 }
    }
    return count
  }

  private func forEachDescendant(of node: Node, _ body: (Node) -> Void) {
    for child in node.children {
      body(child)
      forEachDescendant(of: child, body)
    }
  }
}
