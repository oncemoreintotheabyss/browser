import DOM
import Infra

/// Not a candidate design but the real thing: `DOMTree` driven through its
/// public API, the way other packages will use it. It does more work per node
/// than the candidates do (names are strings, classes are an attribute that is
/// parsed when read, appends are checked for validity), so its row shows what
/// the chosen design costs once the standard's rules are on top of it.
struct PublicAPITree: Candidate {
  static let title = "DOMTree through its public API"
  static let bytesPerNode = 32

  private static let names = (0..<Workload.nameCount).map { "name\($0)" }
  private static let classNames = (0..<Workload.classNameCount).map { "class\($0)" }

  private var tree = DOMTree()
  private var document: NodeID

  init() {
    document = tree.createDocument(language: .html)
  }

  mutating func build(_ workload: Workload) {
    if workload.recordsChanges { tree.startRecordingChanges() }
    defer { _ = tree.takeChanges() }
    let fragment = tree.createDocumentFragment(in: document)
    var current = fragment
    for step in workload.steps {
      switch step {
      case .close:
        current = tree.parent(of: current) ?? fragment
      case .open(let name, let className):
        let element = tree.createElement(
          localName: Self.names[Int(name)],
          namespace: .htmlNamespace,
          in: document
        )
        let classAttribute = Attribute(localName: "class", value: Self.classNames[Int(className)])
        tree.setAttribute(classAttribute, on: element)
        _ = try? tree.append(element, to: current)
        current = element
      case .text:
        let text = tree.createTextNode("text", in: document)
        _ = try? tree.append(text, to: current)
      }
    }
    document = fragment
  }

  func countElements(named name: UInt32) -> Int {
    guard name != textName else { return 0 }
    let wanted = Self.names[Int(name)]
    var count = 0
    var next = tree.following(document, within: document)
    while let node = next {
      if tree.localName(of: node) == wanted { count += 1 }
      next = tree.following(node, within: document)
    }
    return count
  }

  func countElements(withClassName className: UInt32) -> Int {
    let wanted = Self.classNames[Int(className)]
    var count = 0
    var next = tree.following(document, within: document)
    while let node = next {
      if tree.hasClass(wanted, of: node) { count += 1 }
      next = tree.following(node, within: document)
    }
    return count
  }

  func sumOfDepths() -> Int {
    var sum = 0
    var next = tree.following(document, within: document)
    while let node = next {
      var ancestor = tree.parent(of: node)
      while let current = ancestor {
        sum += 1
        ancestor = tree.parent(of: current)
      }
      next = tree.following(node, within: document)
    }
    return sum
  }

  mutating func rotateChildren(ofElementsNamed name: UInt32) -> Int {
    let wanted = Self.names[Int(name)]
    var matches: [NodeID] = []
    var next = tree.following(document, within: document)
    while let node = next {
      if tree.localName(of: node) == wanted, tree.firstChild(of: node) != tree.lastChild(of: node) {
        matches.append(node)
      }
      next = tree.following(node, within: document)
    }
    for node in matches {
      guard let first = tree.firstChild(of: node) else { continue }
      _ = try? tree.append(first, to: node)
    }
    return matches.count
  }
}
