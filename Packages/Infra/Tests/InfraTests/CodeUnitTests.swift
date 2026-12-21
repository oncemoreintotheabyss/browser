import Foundation
import Testing

@testable import Infra

/// Infra's operations on UTF-16 code units, against
/// `Tests/Fixtures/infra/CodeUnits/operations.json`.
struct CodeUnitTests {
  static let file = "CodeUnits/operations.json"

  @Test func aScalarValueStringHasNoLoneSurrogate() throws {
    for entry in try Fixtures.cases(Self.file, operation: "scalarValueString") {
      let input = try Fixtures.codeUnits(entry[0])
      #expect(input.isScalarValueString == entry[1] as? Bool, "\(input)")
    }
  }

  @Test func convertingReplacesEachLoneSurrogateWithUFFFD() throws {
    for entry in try Fixtures.cases(Self.file, operation: "convertToScalarValueString") {
      let input = try Fixtures.codeUnits(entry[0])
      #expect(input.convertedToScalarValueString() == entry[1] as? String, "\(input)")
    }
  }
}
