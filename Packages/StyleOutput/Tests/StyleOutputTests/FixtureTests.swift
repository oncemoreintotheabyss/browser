import Foundation
import StyleOutput
import Testing

/// What must hold for every fixture other packages build against.
@Suite struct FixtureTests {
  @Test(arguments: Fixture.allCases)
  func decodes(fixture: Fixture) throws {
    let tree = try fixture.styledTree()

    #expect(tree.root == StyledNodeID(index: 0))
  }

  @Test(arguments: Fixture.allCases)
  func survivesEncodingAndDecoding(fixture: Fixture) throws {
    let tree = try fixture.styledTree()

    let encoded = try JSONEncoder().encode(tree)
    let decoded = try JSONDecoder().decode(StyledTree.self, from: encoded)

    #expect(decoded == tree)
  }

  @Test(arguments: Fixture.allCases)
  func numbersNodesInDocumentOrder(fixture: Fixture) throws {
    let tree = try fixture.styledTree()
    var visited: [StyledNodeID] = []
    var pending = tree.root.map { [$0] } ?? []

    while let node = pending.popLast() {
      visited.append(node)
      pending.append(contentsOf: tree.children(of: node).reversed())
    }

    #expect(visited == (0..<tree.count).map(StyledNodeID.init(index:)))
  }

  @Test(arguments: InvalidFixture.allCases)
  func refusesInvalidFiles(fixture: InvalidFixture) throws {
    let data = try fixture.data()

    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(StyledTree.self, from: data)
    }
  }

  @Test func everyFixtureFileIsListed() throws {
    let names = try jsonFileNames(in: Fixture.folder)
    let invalidNames = try jsonFileNames(in: Fixture.folder.appending(path: "invalid"))

    #expect(names == Fixture.allCases.map(\.rawValue).sorted())
    #expect(invalidNames == InvalidFixture.allCases.map(\.rawValue).sorted())
  }

  private func jsonFileNames(in folder: URL) throws -> [String] {
    let files = try FileManager.default.contentsOfDirectory(atPath: folder.path())
    return files.filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }.sorted()
  }
}
