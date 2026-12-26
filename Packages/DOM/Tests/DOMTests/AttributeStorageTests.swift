import Testing

@testable import DOM

/// Attributes live in one array for the whole tree (see `AttributeSlots.swift`).
/// These change elements' attributes in the orders that move, empty, and
/// compact that array, and check every element still has its own.
@Suite struct AttributeStorageTests {
  var tree = DOMTree()
  let document: NodeID

  init() {
    document = tree.createDocument(language: .html)
  }

  func names(of element: NodeID) -> [String] {
    tree.attributes(of: element).map { "\($0.localName)=\($0.value)" }
  }

  @Test mutating func anElementGrowsAfterAnotherElementGotAttributes() throws {
    let first = try tree.createElement("div", in: document)
    try tree.setAttribute("a", "1", on: first)
    let second = try tree.createElement("div", in: document)
    try tree.setAttribute("b", "2", on: second)
    try tree.setAttribute("c", "3", on: first)
    try tree.setAttribute("d", "4", on: second)
    #expect(names(of: first) == ["a=1", "c=3"])
    #expect(names(of: second) == ["b=2", "d=4"])
  }

  @Test mutating func removingAnAttributeKeepsTheOthersInOrder() throws {
    let first = try tree.createElement("div", in: document)
    for name in ["a", "b", "c"] { try tree.setAttribute(name, name, on: first) }
    let second = try tree.createElement("div", in: document)
    try tree.setAttribute("x", "x", on: second)
    tree.removeAttribute("b", from: first)
    try tree.setAttribute("x", "y", on: second)
    #expect(names(of: first) == ["a=a", "c=c"])
    #expect(names(of: second) == ["x=y"])
    tree.removeAttribute("x", from: second)
    try tree.setAttribute("d", "d", on: first)
    #expect(names(of: first) == ["a=a", "c=c", "d=d"])
    #expect(names(of: second).isEmpty)
  }

  @Test mutating func removingTheLastStoredAttributesLeavesEveryElementReadable() throws {
    let first = try tree.createElement("div", in: document)
    try tree.setAttribute("a", "1", on: first)
    let second = try tree.createElement("div", in: document)
    try tree.setAttribute("b", "2", on: second)
    tree.removeAttribute("b", from: second)
    tree.removeAttribute("a", from: first)
    #expect(names(of: first).isEmpty)
    #expect(names(of: second).isEmpty)
    try tree.setAttribute("c", "3", on: second)
    #expect(names(of: second) == ["c=3"])
  }

  @Test mutating func manyChangesAcrossManyElementsKeepEveryElementsAttributes() throws {
    var elements: [NodeID] = []
    for _ in 0..<50 { elements.append(try tree.createElement("div", in: document)) }
    for round in 0..<100 {
      for (index, element) in elements.enumerated() {
        try tree.setAttribute("r\(round)", "\(index)", on: element)
        if round >= 2 { tree.removeAttribute("r\(round - 2)", from: element) }
      }
    }
    for (index, element) in elements.enumerated() {
      #expect(names(of: element) == ["r98=\(index)", "r99=\(index)"])
    }
    #expect(tree.attributeSlots.count - tree.unusedAttributeSlotCount == 100)
    #expect(tree.attributeSlots.count < 2 * 2_048)
  }

  @Test mutating func aCopyHasItsOwnAttributes() throws {
    let original = try tree.createElement("div", in: document)
    try tree.setAttribute("id", "one", on: original)
    try tree.setAttribute("class", "a", on: original)
    let copy = tree.clone(original, subtree: false)
    try tree.setAttribute("class", "b", on: copy)
    try tree.setAttribute("title", "t", on: original)
    #expect(names(of: original) == ["id=one", "class=a", "title=t"])
    #expect(names(of: copy) == ["id=one", "class=b"])
  }

  @Test mutating func aReclaimedElementsAttributesAreNotInherited() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("id", "gone", on: element)
    tree.reclaim(keeping: [document])
    let reused = try tree.createElement("div", in: document)
    #expect(reused.row == element.row)
    #expect(names(of: reused).isEmpty)
    #expect(tree.element(withID: "gone", in: document) == nil)
  }
}
