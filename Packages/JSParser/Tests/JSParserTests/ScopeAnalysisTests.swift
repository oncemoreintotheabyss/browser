import Foundation
import JSParser
import Testing

/// Analyzes every source in `Tests/Fixtures/Scopes/` and compares the dump with the listing next to
/// it.
///
/// To add a case, add `name.js` (or `name.mjs` for a Module), run the tests once with
/// `JSPARSER_RECORD_FIXTURES=1` to write `name.js.scopes`, then read the listing and check it against
/// the specification before committing it.
@Suite struct ScopeAnalysisTests {
  static let fixtures = Fixture.all(in: "Scopes", listing: .scopes)

  @Test func fixturesExist() {
    #expect(!Self.fixtures.isEmpty)
  }

  @Test(arguments: Self.fixtures)
  func analysisMatches(fixture: Fixture) throws {
    if ProcessInfo.processInfo.environment["JSPARSER_RECORD_FIXTURES"] != nil {
      try fixture.recordIfMissing()
    }
    #expect(try fixture.actualListing() == fixture.expectedListing())
  }

  /// A named function expression opens its `functionName` scope and then its `function` scope, and
  /// its name is both declared there and referenced from inside.
  @Test func findsScopesBindingsAndReferencesByNode() throws {
    let source = try Fixture(path: "Scopes/functions.js", listing: .scopes).source()
    let tree = try JSParser(source: source, sourceType: .script).parse()
    let analysis = JSScopeAnalysis(tree: tree)
    let function = try #require(
      tree.nodes.indices.map { JSNodeID(index: UInt32($0)) }.first {
        if case .functionExpression(let parts) = tree[$0].kind { parts.name != nil } else { false }
      })
    #expect(
      analysis.scopes(openedBy: function).map { analysis[$0].kind } == [.functionName, .function])
    guard case .functionExpression(let parts) = tree[function].kind, let name = parts.name else {
      return
    }
    let binding = try #require(analysis.binding(declaredBy: name))
    #expect(analysis[binding].kind == .functionName)
    let uses = analysis.references.filter { $0.binding == binding }
    #expect(uses.count == 1)
    #expect(uses.first.flatMap { analysis.reference(at: $0.node) } == uses.first)
  }

  /// A class declaration's name gives the binding it makes in the enclosing scope.
  @Test func classDeclarationNameIsTheOuterBinding() throws {
    let source = try Fixture(path: "Scopes/classes.js", listing: .scopes).source()
    let tree = try JSParser(source: source, sourceType: .script).parse()
    let analysis = JSScopeAnalysis(tree: tree)
    let name = try #require(analysis.bindings.first { $0.kind == .className }?.node)
    let binding = try #require(analysis.binding(declaredBy: name))
    #expect(analysis[binding].kind == .class)
  }
}
