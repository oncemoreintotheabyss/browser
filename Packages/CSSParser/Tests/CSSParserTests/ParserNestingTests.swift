import CSSParser
import Foundation
import Testing

/// The parser follows blocks and functions only so deep, so that hostile
/// input cannot overflow the stack.
struct ParserNestingTests {
  /// `Tests/Fixtures/Parser/deep-nesting.css` opens twenty thousand blocks
  /// and functions, one inside the other, and closes them all.
  @Test func nestingPastTheLimitIsDropped() throws {
    let file = TokenizerCorpus.packageFolder.appending(
      path: "Tests/Fixtures/Parser/deep-nesting.css")
    var parser = CSSSyntaxParser(try String(contentsOf: file, encoding: .utf8))
    let values = parser.parseComponentValueList()

    // The outermost block, a space, the identifier after it, and the newline
    // that ends the file.
    try #require(values.count == 4)
    // 128 blocks and functions with contents, and inside them the one that
    // went too deep, which comes out empty.
    #expect(depth(of: values[0]) == 129)
    #expect(parser.parseErrors.map(\.kind) == [.nestingTooDeep])
    let after = CSSToken(kind: .identifier("after"), sourceRange: 45001..<45006)
    #expect(values[2] == .token(after))
  }

  private func depth(of value: CSSComponentValue) -> Int {
    switch value {
    case .block(let block): 1 + (block.value.map(depth).max() ?? 0)
    case .function(let function): 1 + (function.value.map(depth).max() ?? 0)
    case .token: 0
    }
  }
}
