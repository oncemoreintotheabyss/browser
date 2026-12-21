import ConformanceRunner
import Foundation
import Testing

@testable import Infra

/// Infra's operations on UTF-16 code units, against
/// `Tests/Fixtures/infra/CodeUnits/operations.json`, a home-grown row.
struct CodeUnitTests {
  static let file = "CodeUnits/operations.json"

  static let checks: [String: HomeGrownRow.Check] = [
    // Converting replaces each lone surrogate with U+FFFD.
    "convertToScalarValueString": { entry in
      let input = try Fixtures.codeUnits(entry[0])
      return .comparing(
        expected: entry[1] as? String, actual: input.convertedToScalarValueString())
    },
    // A scalar value string has no lone surrogate.
    "scalarValueString": { entry in
      let input = try Fixtures.codeUnits(entry[0])
      return .comparing(expected: entry[1] as? Bool, actual: input.isScalarValueString)
    },
  ]

  @Test func checksEachOperationInTheFixtures() throws {
    let results = try HomeGrownRow.results(ofOperationsIn: Self.file, checks: Self.checks)
    try HomeGrownRow.check(Self.file, results)
  }
}
