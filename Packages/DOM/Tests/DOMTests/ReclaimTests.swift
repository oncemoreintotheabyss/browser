import Testing

@testable import DOM

/// Freeing nodes nothing can reach, and catching `NodeID`s that outlived them.
@Suite struct ReclaimTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  var document: NodeID { fixture.document }

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
  }

  @Test mutating func everyNodeIsValidUntilReclaimed() throws {
    let div = try tree.createElement("div", in: document)
    #expect(tree.isValid(div))
    #expect(tree.isValid(document))
    let freed = tree.reclaim(keeping: [document])
    #expect(freed == 1)
    #expect(!tree.isValid(div))
    #expect(tree.isValid(document))
  }

  @Test mutating func aKeptNodeKeepsItsWholeTree() throws {
    let section = try tree.createElement("section", in: document)
    let child = try tree.append(tree.createElement("p", in: section), to: section)
    let text = try tree.append(tree.createTextNode("x", in: section), to: child)
    let other = try tree.createElement("div", in: document)
    let freed = tree.reclaim(keeping: [text])
    #expect(freed == 1)
    #expect(tree.isValid(section))
    #expect(tree.isValid(child))
    #expect(!tree.isValid(other))
    // The kept tree's node document stays: ownerDocument can reach it.
    #expect(tree.isValid(document))
  }

  @Test mutating func aDocumentKeepsItsDescendants() throws {
    let removed = try tree.createElement("div", in: document)
    try tree.append(removed, to: fixture.body)
    tree.remove(removed)
    #expect(tree.reclaim(keeping: [document]) == 1)
    #expect(tree.isValid(fixture.body))
    #expect(tree.isValid(fixture.doctype))
    #expect(!tree.isValid(removed))
  }

  @Test mutating func aTemplateKeepsItsContentsAndTheirOwner() throws {
    let template = try tree.append(tree.createElement("template", in: document), to: fixture.body)
    let contents = try #require(tree.templateContents(of: template))
    let inside = try tree.append(tree.createElement("p", in: document), to: contents)
    #expect(tree.reclaim(keeping: [document]) == 0)
    #expect(tree.isValid(inside))
    #expect(tree.isValid(tree.nodeDocument(of: contents)))
  }

  @Test mutating func contentsKeepTheirTemplate() throws {
    let template = try tree.createElement("template", in: document)
    let contents = try #require(tree.templateContents(of: template))
    #expect(tree.reclaim(keeping: [document, contents]) == 0)
    #expect(tree.host(of: contents) == template)
  }

  @Test mutating func aFreedRowIsReusedUnderANewGeneration() throws {
    let first = try tree.createElement("div", in: document)
    try tree.setAttribute("id", "gone", on: first)
    tree.reclaim(keeping: [document])
    let second = try tree.createElement("span", in: document)
    #expect(second != first)
    #expect(!tree.isValid(first))
    #expect(tree.isValid(second))
    #expect(tree.localName(of: second) == "span")
    #expect(tree.attributes(of: second).isEmpty)
    try tree.append(second, to: fixture.body)
    #expect(tree.element(withID: "gone", in: document) == nil)
  }

  @Test mutating func freedCharacterDataAndTargetsAreForgotten() throws {
    let text = tree.createTextNode("old", in: document)
    let instruction = tree.createProcessingInstruction(
      uncheckedTarget: "target",
      data: "data",
      in: document
    )
    tree.reclaim(keeping: [document])
    let comment = tree.createComment("new", in: document)
    let newInstruction = tree.createProcessingInstruction(
      uncheckedTarget: "other",
      data: "",
      in: document
    )
    #expect(!tree.isValid(text))
    #expect(!tree.isValid(instruction))
    #expect(tree.data(of: comment) == "new")
    #expect(tree.target(of: newInstruction) == "other")
  }

  @Test mutating func anUnkeptDocumentIsFreedWithItsTree() throws {
    let other = try HTMLDocumentFixture(in: &tree)
    let template = try tree.createElement("template", in: other.document)
    let count = tree.descendants(of: other.document).count
    // The other document, its descendants, the template, its contents, and
    // the other document's inert template document.
    #expect(tree.reclaim(keeping: [document]) == 1 + count + 1 + 1 + 1)
    #expect(!tree.isValid(other.document))
    #expect(!tree.isValid(template))
  }

  @Test mutating func reclaimingTwiceFreesNothingMore() throws {
    _ = try tree.createElement("div", in: document)
    #expect(tree.reclaim(keeping: [document]) == 1)
    #expect(tree.reclaim(keeping: [document]) == 0)
  }

  @Test mutating func aRowIsRetiredBeforeItsGenerationRepeats() throws {
    let first = tree.createComment("0", in: document)
    let rowCount = tree.rows.count
    var latest = first
    for _ in 1..<Int(UInt16.max) {
      tree.reclaim(keeping: [document])
      latest = tree.createComment("again", in: document)
    }
    #expect(latest.row == first.row)
    #expect(tree.rows.count == rowCount)
    tree.reclaim(keeping: [document])
    let next = tree.createComment("new row", in: document)
    #expect(next.row != first.row)
    #expect(tree.rows.count == rowCount + 1)
    #expect(!tree.isValid(first))
  }

  @Test mutating func aStaleIDIsNotEqualToTheNodeInItsRow() throws {
    let first = tree.createTextNode("a", in: document)
    tree.reclaim(keeping: [document])
    let second = tree.createTextNode("b", in: document)
    var seen: Set<NodeID> = [first]
    #expect(!seen.contains(second))
    seen.insert(second)
    #expect(seen.count == 2)
  }
}
