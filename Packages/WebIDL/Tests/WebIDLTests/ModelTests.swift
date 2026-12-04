import Foundation
import Testing
import WebIDL

/// Merges and validates each fixture in `Tests/Fixtures/Merge/` and `Tests/Fixtures/Validation/`.
/// A merge fixture's `.merged` listing is every interface written flattened, then the
/// diagnostics; a validation fixture's `.diagnostics` listing is the diagnostics alone.
@Suite struct ModelTests {
  static let mergeFixtures = Fixture.all(in: "Merge", listing: "merged")
  static let validationFixtures = Fixture.all(in: "Validation", listing: "diagnostics")

  @Test func fixturesExist() {
    #expect(!Self.mergeFixtures.isEmpty)
    #expect(!Self.validationFixtures.isEmpty)
  }

  @Test(arguments: Self.mergeFixtures)
  func mergedInterfacesMatch(fixture: Fixture) throws {
    let model = try Self.model(of: fixture)
    let writer = IDLWriter(showsLocations: true)
    var listing = model.interfaces.keys.sorted().compactMap { model.interfaces[$0] }
      .map { writer.writeFlattened($0, in: model) }.joined(separator: "\n")
    listing += model.diagnostics.map { "\n\($0)" }.joined()
    try fixture.expectListing(listing + "\n")
  }

  @Test(arguments: Self.validationFixtures)
  func diagnosticsMatch(fixture: Fixture) throws {
    let model = try Self.model(of: fixture)
    try fixture.expectListing(model.diagnostics.map { "\($0)\n" }.joined())
  }

  @Test(arguments: Self.mergeFixtures + Self.validationFixtures)
  func modelRoundTripsThroughJSON(fixture: Fixture) throws {
    let model = try Self.model(of: fixture)
    let data = try JSONEncoder().encode(model)
    #expect(try JSONDecoder().decode(IDLModel.self, from: data) == model)
  }

  private static func model(of fixture: Fixture) throws -> IDLModel {
    let fragment = IDLParser(source: try fixture.source(), sourceName: fixture.sourceName).parse()
    return IDLModel(fragments: [fragment])
  }
}
