import CSSParser
import Foundation
import Testing

/// The stylesheets in the `tests-community` folder of css-tokenizer-tests
/// are what well-known projects ship, so the parser should get through them
/// without a single parse error. The corpus has no expected rules for them;
/// this only checks that nothing in real-world CSS trips the parser up.
@Test func communityStylesheetsParseWithoutErrors() throws {
  let corpus = TokenizerCorpus(folder: "tests-community")
  for category in try corpus.categories() {
    for caseName in try corpus.cases(in: category) {
      let file = corpus.testsFolder.appending(path: "\(category)/\(caseName)/source.css")
      var parser = CSSSyntaxParser(try String(contentsOf: file, encoding: .utf8))
      let rules = parser.parseStylesheet()
      #expect(!rules.isEmpty, "\(category)/\(caseName)")
      #expect(parser.parseErrors.isEmpty, "\(category)/\(caseName)")
    }
  }
}
