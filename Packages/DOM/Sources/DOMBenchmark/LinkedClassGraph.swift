import ObjectiveC

/// Candidate (a2): a class graph tuned the way engines written in C++ do it. Each
/// node is an object holding five links; a parent owns its first child and each
/// node owns its next sibling, and the three back links are unowned and unchecked
/// so that following them costs no reference counting.
struct LinkedClassGraph: Candidate {
  final class Node {
    let name: UInt32
    let className: UInt32
    let data: String
    unowned(unsafe) var parent: Node?
    var firstChild: Node?
    unowned(unsafe) var lastChild: Node?
    unowned(unsafe) var previousSibling: Node?
    var nextSibling: Node?

    init(name: UInt32, className: UInt32, data: String) {
      self.name = name
      self.className = className
      self.data = data
    }

    func append(_ node: Node) {
      node.parent = self
      if let last = lastChild {
        node.previousSibling = last
        last.nextSibling = node
      } else {
        firstChild = node
      }
      lastChild = node
    }

    func removeFirstChild() -> Node? {
      guard let first = firstChild else { return nil }
      let second = first.nextSibling
      first.nextSibling = nil
      first.parent = nil
      second?.previousSibling = nil
      if second == nil { lastChild = nil }
      firstChild = second
      return first
    }

    // Without this, releasing a node releases its next sibling from inside its
    // own deinitializer, and a long run of siblings overflows the stack.
    deinit {
      var pending = nextSibling
      nextSibling = nil
      while pending != nil, isKnownUniquelyReferenced(&pending) {
        let following = pending?.nextSibling
        pending?.nextSibling = nil
        pending = following
      }
    }
  }

  static let title = "class graph, sibling links, unowned(unsafe) back links"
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
        current.append(node)
        current = node
      case .text:
        current.append(Node(name: textName, className: 0, data: "text"))
      }
    }
  }

  func countElements(named name: UInt32) -> Int {
    var count = 0
    var next = following(root)
    while let node = next {
      if node.name == name { count += 1 }
      next = following(node)
    }
    return count
  }

  func countElements(withClassName className: UInt32) -> Int {
    var count = 0
    var next = following(root)
    while let node = next {
      if node.name != textName, node.className == className { count += 1 }
      next = following(node)
    }
    return count
  }

  func sumOfDepths() -> Int {
    var sum = 0
    var next = following(root)
    while let node = next {
      var ancestor = node.parent
      while let current = ancestor {
        sum += 1
        ancestor = current.parent
      }
      next = following(node)
    }
    return sum
  }

  mutating func rotateChildren(ofElementsNamed name: UInt32) -> Int {
    var matches: [Node] = []
    var next = following(root)
    while let node = next {
      if node.name == name, let first = node.firstChild, first.nextSibling != nil {
        matches.append(node)
      }
      next = following(node)
    }
    for node in matches {
      if let first = node.removeFirstChild() { node.append(first) }
    }
    return matches.count
  }

  /// The node after `node` in tree order, or nil at the end of the tree.
  private func following(_ node: Node) -> Node? {
    if let child = node.firstChild { return child }
    var current = node
    while true {
      if let sibling = current.nextSibling { return sibling }
      guard let parent = current.parent else { return nil }
      current = parent
    }
  }
}
