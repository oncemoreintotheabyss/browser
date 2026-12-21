import Foundation
import JSBytecode
import JSParser
import Testing

/// Each `.js` file under `Tests/Fixtures/` is a Script, or under
/// `Tests/Fixtures/IndirectEval/` indirect eval code; the `.bytecode` file
/// beside it is its expected disassembly. Run with
/// `JSBYTECODE_RECORD_FIXTURES=1` to write missing expectations, then read
/// them before committing.
@Suite struct DisassemblyFixtureTests {
  static let fixtures = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().appending(path: "Fixtures")

  static var sources: [String] {
    let enumerator = FileManager.default.enumerator(at: fixtures, includingPropertiesForKeys: nil)
    let urls = (enumerator?.allObjects as? [URL]) ?? []
    return urls.filter { $0.pathExtension == "js" }
      .map { String($0.path.dropFirst(fixtures.path.count + 1)) }.sorted()
  }

  @Test(arguments: sources)
  func disassembly(_ relativePath: String) throws {
    let source = try String(
      contentsOf: Self.fixtures.appending(path: relativePath), encoding: .utf8)
    let expectedURL = Self.fixtures.appending(path: relativePath + ".bytecode")
    let isIndirectEval = relativePath.hasPrefix("IndirectEval/")
    let actual = try Self.compile(source, isIndirectEval: isIndirectEval).disassembly()
    guard let expected = try? String(contentsOf: expectedURL, encoding: .utf8) else {
      if ProcessInfo.processInfo.environment["JSBYTECODE_RECORD_FIXTURES"] == "1" {
        try actual.write(to: expectedURL, atomically: true, encoding: .utf8)
        return
      }
      Issue.record("No expected disassembly for \(relativePath)")
      return
    }
    #expect(actual == expected)
  }

  private static func compile(_ source: String, isIndirectEval: Bool) throws -> CodeBlock {
    guard isIndirectEval else { return try JSCompiler.compileScript(source: source) }
    let tree = try JSParser(source: source, sourceType: .script).parse()
    return try JSCompiler.compileIndirectEval(
      tree, analysis: JSScopeAnalysis(tree: tree), source: source)
  }
}
