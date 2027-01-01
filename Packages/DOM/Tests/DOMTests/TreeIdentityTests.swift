import DOM
import Testing

/// What tells a reader that cached something computed from one tree that it was given another.
@Suite struct TreeIdentityTests {
  @Test func twoTreesBuiltAlikeDifferThoughTheirCountsAndIDsAreEqual() throws {
    var first = DOMTree()
    var second = DOMTree()
    let document = first.createDocument(language: .html)
    let sameDocument = second.createDocument(language: .html)
    try first.append(first.createElement("p", in: document), to: document)
    try second.append(second.createElement("p", in: sameDocument), to: sameDocument)

    #expect(document == sameDocument)
    #expect(first.mutationCount == second.mutationCount)
    #expect(first.identity != second.identity)
  }

  @Test func aMutationLeavesTheIdentityAlone() throws {
    var tree = DOMTree()
    let before = tree.identity
    let document = tree.createDocument(language: .html)
    try tree.append(tree.createElement("p", in: document), to: document)

    #expect(tree.identity == before)
  }

  @Test func aCopyHasTheOriginalsIdentity() {
    let tree = DOMTree()
    let copy = tree

    #expect(copy.identity == tree.identity)
  }
}
