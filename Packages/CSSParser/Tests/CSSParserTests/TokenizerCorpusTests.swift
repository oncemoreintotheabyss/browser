import Foundation
import Testing

/// The conformance ratchet. Every corpus case either passes or is listed as
/// an expected failure. A case that fails without being listed fails the
/// test, and so does a listed case that passes, so the lists only shrink.
///
/// After making more cases pass, run
/// `CSS_PARSER_TIGHTEN_RATCHET=1 script/test` to drop them from the lists.
/// Tightening never adds a case to a list.
@Test(arguments: ["tests", "tests-community"])
func tokenizerCorpusMatchesExpectedFailures(folder: String) throws {
  let corpus = TokenizerCorpus(folder: folder)
  let isTightening = ProcessInfo.processInfo.environment["CSS_PARSER_TIGHTEN_RATCHET"] != nil
  var passingCount = 0
  var totalCount = 0
  var expectedFailureCount = 0

  for category in try corpus.categories() {
    let cases = try corpus.cases(in: category)
    let failing = Set(try cases.filter { try !corpus.passes(category: category, case: $0) })
    let expectedFailures = corpus.expectedFailures(in: category)
    passingCount += cases.count - failing.count
    totalCount += cases.count
    expectedFailureCount += expectedFailures.count

    let unexpectedFailures = failing.subtracting(expectedFailures).sorted()
    let unexpectedPasses = expectedFailures.subtracting(failing).sorted()
    #expect(unexpectedFailures.isEmpty, "\(category): not expected to fail: \(unexpectedFailures)")
    if isTightening {
      try corpus.writeExpectedFailures(expectedFailures.intersection(failing), in: category)
    } else {
      #expect(
        unexpectedPasses.isEmpty,
        "\(category): passing, remove from the expected failures: \(unexpectedPasses)")
    }
  }

  print("css-tokenizer-tests/\(folder): \(passingCount) / \(totalCount) passing")
  try ConformanceResult(
    name: "css-tokenizer-tests",
    area: .css,
    suite: "css-tokenizer-tests",
    path: folder,
    passing: passingCount,
    total: totalCount,
    upstreamTotal: totalCount,
    expectedFailures: expectedFailureCount
  ).write()
}
