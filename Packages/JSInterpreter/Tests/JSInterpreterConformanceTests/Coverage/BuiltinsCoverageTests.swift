import ConformanceRunner
import Testing

/// Every built-in ECMA-262 and ECMA-402 define is in a fresh realm, or is in a gap list in
/// `Tests/CoverageGaps/ecma262/` or `ecma402/` with an issue or a support decision (#3437).
struct BuiltinsCoverageTests {
  static let suites = PackageFolders(containing: #filePath).suites

  @Test func everyECMA262BuiltinIsImplementedOrListed() throws {
    try check("ecma262", moduleDepth: 2)
  }

  @Test func everyECMA402BuiltinIsImplementedOrListed() throws {
    try check("ecma402", moduleDepth: 1)
  }

  func check(_ spec: String, moduleDepth: Int) throws {
    let biblio = ECMAScriptBiblio(
      file: Self.suites.appending(path: "\(spec)-biblio/package/biblio.json"))
    let builtins = try biblio.builtins(moduleDepth: moduleDepth)
    let implemented = try ImplementedBuiltins().ids(of: builtins.map(\.path))
    let upstream = builtins.map { CoverageFeature(id: $0.path.id, module: $0.module) }
    try CoverageCheck(name: spec, upstream: upstream, implemented: implemented).check()
  }
}
