import Foundation
import JSBytecode
import JSParser
import Testing

/// Each `.js` file under `Tests/Fixtures/` is a Script, or under
/// `Tests/Fixtures/IndirectEval/` indirect eval code, or under
/// `Tests/Fixtures/Modules/` a Module; the `.bytecode` file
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
    let actual: String
    do {
      actual = try Self.compile(source, at: relativePath).disassembly()
    } catch let error as JSCompileError where error.isSyntaxError {
      // Direct eval code its scope makes a SyntaxError.
      actual = "SyntaxError: \(error.message)\n"
    }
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

  private static func compile(_ source: String, at relativePath: String) throws -> CodeBlock {
    if relativePath.hasPrefix("DirectEvalCode/") { return try compileDirectEval(source) }
    if relativePath.hasPrefix("Modules/") {
      let tree = try JSParser(source: source, sourceType: .module).parse()
      return try JSCompiler.compileModule(
        tree, analysis: JSScopeAnalysis(tree: tree), source: source)
    }
    guard relativePath.hasPrefix("IndirectEval/") else {
      return try JSCompiler.compileScript(source: source)
    }
    let tree = try JSParser(source: source, sourceType: .script).parse()
    return try JSCompiler.compileIndirectEval(
      tree, analysis: JSScopeAnalysis(tree: tree), source: source)
  }

  /// A fixture under `DirectEvalCode/` is a Script with one `eval(...)`
  /// call, then a line `// eval code:`, then the eval code, compiled
  /// against that call's site.
  private static func compileDirectEval(_ source: String) throws -> CodeBlock {
    let parts = source.split(separator: "// eval code:\n", maxSplits: 1)
    let caller = try JSCompiler.compileScript(source: String(parts[0]))
    guard let site = Self.directEvalSites(in: caller).first, parts.count == 2 else {
      throw FixtureError(message: "A direct eval fixture needs one eval call and eval code")
    }
    let evalSource = String(parts[1])
    let options = JSEvalOptions(
      isStrict: site.isStrict, allowsNewTarget: site.allowances.contains(.newTarget),
      allowsSuperProperty: site.allowances.contains(.superProperty),
      allowsSuperCall: site.allowances.contains(.superCall),
      forbidsArguments: site.allowances.contains(.forbidsArguments),
      privateNames: privateNames(visibleAt: site))
    let tree = try JSParser(source: evalSource, sourceType: .script, evalOptions: options).parse()
    return try JSCompiler.compileDirectEval(
      tree, analysis: JSScopeAnalysis(tree: tree), source: evalSource, site: site)
  }

  /// The private names the site lists, without their `#`.
  private static func privateNames(visibleAt site: DirectEvalSite) -> Set<String> {
    let bindings = site.scopes.flatMap(\.bindings).filter { $0.kind == .privateName }
    return Set(bindings.map { String(decoding: $0.name.dropFirst(), as: UTF16.self) })
  }

  private static func directEvalSites(in code: CodeBlock) -> [DirectEvalSite] {
    code.directEvalSites + code.functions.flatMap { directEvalSites(in: $0) }
  }
}

struct FixtureError: Error {
  var message: String
}
