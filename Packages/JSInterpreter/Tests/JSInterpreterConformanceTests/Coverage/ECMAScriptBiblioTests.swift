import ConformanceRunner
import Testing

struct ECMAScriptBiblioTests {
  static let biblio = ECMAScriptBiblio(
    file: PackageFolders(containing: #filePath).fixtures.appending(
      path: "BuiltinsCoverage/biblio.json"))

  @Test func listsEachBuiltinOnceWithTheSectionThatDefinesIt() throws {
    let features = try Self.biblio.builtins(moduleDepth: 2)
    #expect(
      features.map(\.path.id) == [
        "NativeError", "NativeError.prototype.message", "get RegExp.prototype.flags", "globalThis",
        "parseInt",
      ])
    #expect(
      features.map(\.module) == [
        "error-objects", "error-objects", "regexp-regular-expression-objects",
        "value-properties-of-the-global-object", "function-properties-of-the-global-object",
      ])
  }

  @Test func readsThePinnedBiblios() throws {
    let suites = PackageFolders(containing: #filePath).suites
    let ecma262 = try ECMAScriptBiblio(
      file: suites.appending(path: "ecma262-biblio/package/biblio.json")
    ).builtins(moduleDepth: 2)
    #expect(
      ecma262.contains { $0.path.id == "Array.prototype.map" && $0.module == "array-objects" })
    #expect(ecma262.contains { $0.path.id == "Math.PI" })
    #expect(ecma262.contains { $0.path.id == "%TypedArray%.prototype.set" })
    let ecma402 = try ECMAScriptBiblio(
      file: suites.appending(path: "ecma402-biblio/package/biblio.json")
    ).builtins(moduleDepth: 1)
    #expect(
      ecma402.contains {
        $0.path.id == "get Intl.Collator.prototype.compare" && $0.module == "collator-objects"
      })
  }

  @Test func aShallowerDepthGivesWiderModules() throws {
    let modules = try Self.biblio.builtins(moduleDepth: 1).map(\.module)
    #expect(
      modules == [
        "fundamental-objects", "fundamental-objects", "text-processing", "the-global-object",
        "the-global-object",
      ])
  }
}
