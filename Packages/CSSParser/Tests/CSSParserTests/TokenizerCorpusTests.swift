import ConformanceRunner
import Foundation
import Testing

/// The conformance ratchet, on ConformanceRunner. Every corpus case, named
/// `<category>/<case>`, either passes or is listed as an expected failure in
/// `Tests/ExpectedFailures/css-tokenizer-tests/<folder>.txt`. A case that
/// fails without being listed fails the test, and so does a listed case that
/// passes, so the lists only shrink.
@Test(arguments: ["tests", "tests-community"])
func tokenizerCorpusMatchesExpectedFailures(folder: String) throws {
  let corpus = TokenizerCorpus(folder: folder)
  var results: [CaseResult] = []
  for category in try corpus.categories() {
    for testCase in try corpus.cases(in: category) {
      let passed = try corpus.passes(category: category, case: testCase)
      let outcome: Outcome =
        passed ? .pass : .fail(expected: "the corpus's tokens", actual: "different tokens")
      results.append(CaseResult(id: "\(category)/\(testCase)", outcome: outcome))
    }
  }
  let row = ReportRow(
    name: "css-tokenizer-tests", area: .css, suite: "css-tokenizer-tests", path: folder,
    spec: "css-syntax-3")
  try Ratchet(row: row, folders: PackageFolders(package: TokenizerCorpus.packageFolder))
    .check(results)
}
