import Foundation
import Testing
import WPTSubtests

@Suite struct WPTTestFileTests {
  func file(_ path: String) -> WPTTestFile {
    WPTTestFile(path: path, suiteFolder: WPTSubtestCounterTests.suiteFolder)
  }

  @Test func readsTheGlobalsOfAnAnyScript() throws {
    #expect(try file("example/sync.any.js").globals() == ["window", "worker"])
  }

  @Test func anAnyScriptWithoutGlobalsRunsInAWindowAndADedicatedWorker() throws {
    #expect(try file("example/data.any.js").globals() == ["window", "dedicatedworker"])
  }

  @Test func aWindowScriptRunsInAWindow() throws {
    #expect(try file("example/missing-global.window.js").globals() == ["window"])
  }

  @Test func aPageRunsInAWindow() throws {
    #expect(try file("example/page.html").globals() == ["window"])
  }

  @Test func tellsATestharnessPageFromAReftest() throws {
    #expect(try file("example/page.html").kind() == .testharness)
    #expect(try file("example/reftest.html").kind() == .reftest)
    #expect(try file("example/sync.any.js").kind() == .testharness)
  }

  @Test func listsAScriptsMetaScriptsThenItself() throws {
    let scripts = try file("example/data.any.js").scripts()
    #expect(scripts.map(\.path) == ["common/subset-tests.js", "example/data.any.js"])
  }

  @Test func listsAPagesScriptsWithoutTheHarness() throws {
    let scripts = try file("example/page.html").scripts()
    #expect(scripts.map(\.path) == ["example/resources/helper.js", "example/page.html"])
    #expect(scripts.allSatisfy { $0.source != nil })
  }

  @Test func theIDLParserIsReadFromWhereTheServerServesItFrom() throws {
    let scripts = try file("idl/parser.any.js").scripts()
    #expect(scripts.first?.path == "resources/WebIDLParser.js")
    #expect(scripts.first?.source?.contains("self.WebIDL2") == true)
  }

  @Test func theIDLParserIsReadOnlyWhenItsFolderWasFetched() throws {
    let file = WPTTestFile(
      path: "idl/parser.any.js", suiteFolder: WPTSubtestCounterTests.suiteFolder,
      fetchedFolders: ["idl", "resources/webidl2"])
    #expect(try file.scripts().first?.source != nil)
  }

  @Test func aScriptNotFetchedHasNoSource() throws {
    let scripts = try file("example/missing-script.any.js").scripts()
    #expect(scripts.first?.path == "example/resources/not-fetched.js")
    #expect(scripts.first?.source == nil)
  }

  @Test func aScriptOutsideTheFetchedFoldersHasNoSourceThoughTheCheckoutHasIt() throws {
    let file = WPTTestFile(
      path: "example/data.any.js", suiteFolder: WPTSubtestCounterTests.suiteFolder,
      fetchedFolders: ["example"])
    let scripts = try file.scripts()

    #expect(scripts.map(\.path) == ["common/subset-tests.js", "example/data.any.js"])
    #expect(scripts[0].source == nil)
    #expect(scripts[1].source != nil)
  }

  @Test func aScriptInsideTheFetchedFoldersIsRead() throws {
    let file = WPTTestFile(
      path: "example/data.any.js", suiteFolder: WPTSubtestCounterTests.suiteFolder,
      fetchedFolders: ["common", "example"])

    #expect(try file.scripts().allSatisfy { $0.source != nil })
  }

  @Test func aFolderNameIsNotAPrefixOfAnother() throws {
    let file = WPTTestFile(
      path: "example/data.any.js", suiteFolder: WPTSubtestCounterTests.suiteFolder,
      fetchedFolders: ["comm", "example"])

    #expect(try file.scripts()[0].source == nil)
  }

  @Test func readsAPageInTheEncodingItsByteOrderMarkNames() throws {
    #expect(try file("encodings/utf-16le.html").kind() == .testharness)
  }
}
