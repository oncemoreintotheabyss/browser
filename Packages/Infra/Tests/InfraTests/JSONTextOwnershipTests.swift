import Testing

@testable import Infra

/// The parser hands a builder each open list and map to add to without keeping a copy of its
/// own, so that adding to it does not copy it: a copy each time makes a long list take time
/// that grows with the square of its length.
struct JSONTextOwnershipTests {
  @Test(arguments: ["[1, 2, 3]", "{\"a\": 1, \"b\": 2}", "[[1, 2], {\"a\": [3, 4], \"b\": 5}, 6]"])
  func eachListAndMapIsAddedToWithoutAnotherOwner(text: String) throws {
    var builder = OwnershipCheckingBuilder()
    try builder.parseJSONText(text.utf16, maximumDepth: 10)
    #expect(builder.additions > 0)
    #expect(builder.sharedAdditions == 0)
  }
}

/// A builder whose lists and maps are references, which counts each addition made while
/// something else also held the list or map.
private struct OwnershipCheckingBuilder: JSONValueBuilder {
  final class Container {}

  var additions = 0
  var sharedAdditions = 0

  func makeBoolean(_ boolean: Bool, source: Range<Int>) {}
  func makeNull(source: Range<Int>) {}
  func makeNumber(_ number: Double, source: Range<Int>) {}
  func makeString(_ units: [UInt16], source: Range<Int>) {}

  func beginList() -> Container { Container() }

  mutating func append(_ element: Void, to list: inout Container) {
    count(isKnownUniquelyReferenced(&list))
  }

  func endList(_ list: Container) {}

  func beginMap() -> Container { Container() }

  mutating func set(_ key: [UInt16], to value: Void, in map: inout Container) {
    count(isKnownUniquelyReferenced(&map))
  }

  func endMap(_ map: Container) {}

  private mutating func count(_ isUnique: Bool) {
    additions += 1
    if !isUnique { sharedAdditions += 1 }
  }
}
