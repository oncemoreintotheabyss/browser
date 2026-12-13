import ConformanceRunner
import Foundation
import Testing

/// The css-parsing-tests files for CSS Syntax that are not run yet: the rule and declaration
/// files, which follow the 2021 draft (see Decisions). Each still counts toward the suite's
/// upstream total, so the report never marks the parser complete while they are skipped. The
/// `color_*` files test CSS Color, not CSS Syntax, and belong to Style.
@Test(arguments: [
  "blocks_contents",
  "declaration_list",
  "one_declaration",
  "one_rule",
  "rule_list",
  "stylesheet",
  "stylesheet_bytes",
])
func parsingTestsFileIsNotRunYet(name: String) throws {
  let file = TokenizerCorpus.packageFolder
    .appending(path: "Suites/css-parsing-tests/\(name).json")
  // Plain JSON objects: `stylesheet_bytes` gives its inputs as objects, which `JSONValue`
  // does not model.
  let json = try JSONSerialization.jsonObject(with: Data(contentsOf: file))
  let items = try #require(json as? [Any])
  let results = (0..<items.count / 2).map { index in
    CaseResult(
      id: "\(index)", outcome: .skip(.other("follows the 2021 draft of CSS Syntax, see Decisions")))
  }
  try ParsingTestsFile(name: name).ratchet.check(results)
}
