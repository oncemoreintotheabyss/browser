import Foundation
import Testing
import WPTSubtests

@Suite struct WPTSubtestCounterTests {
  static let suiteFolder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures/wpt")

  func count(_ path: String) throws -> WPTSubtestCount {
    try WPTSubtestCounter().count(WPTTestFile(path: path, suiteFolder: Self.suiteFolder))
  }

  @Test func countsEachSubtestOfAScript() throws {
    let count = try count("example/sync.any.js")
    #expect(count.names == ["addition", "truth", "a timeout"])
    #expect(count.isExact)
  }

  @Test func countsSubtestsMadeFromFetchedData() throws {
    let count = try count("example/data.any.js")
    #expect(
      count.names == [
        "Loading data…", "Upper case: a", "Upper case: b", "Upper case: c", "Upper case: d",
      ])
    #expect(count.isExact)
  }

  @Test func runsThePageScriptsInOrderThenLoadThenTimers() throws {
    let count = try count("example/page.html")
    #expect(
      count.names == ["the helper loads", "the helper's value", "after load", "after a timeout"])
    #expect(count.isExact)
  }

  @Test func namesLoneSurrogatesAsTestharnessDoes() throws {
    let count = try count("names/lone-surrogates.any.js")
    #expect(
      count.names == [
        "lead U+d834 alone",
        "trail U+df06 alone",
        "U+d834AU+df06A pair broken",
        "\u{1D306} paired",
        "two leads U+d800U+d801 then a trail U+dc00",
      ])
  }

  /// idlharness.js registers an interface's member subtests only when it finds `Window`.
  @Test func anIDLFileFindsItselfInAWindow() throws {
    let count = try count("idl/exposure.any.js")
    #expect(
      count.names == [
        "a member of an interface exposed in a window", "too few arguments", "a null argument",
      ])
    #expect(count.reasons == [])
  }

  @Test func aReftestIsOneTest() throws {
    let count = try count("example/reftest.html")
    #expect(count.names == ["example/reftest.html"])
    #expect(count.isExact)
  }

  @Test func subtestsBuiltFromMarkupAreALowerBound() throws {
    let count = try count("example/markup.html")
    #expect(count.names == ["before the markup"])
    #expect(!count.isExact)
  }

  @Test func aMissingGlobalIsStoodInFor() throws {
    let count = try count("example/missing-global.window.js")
    #expect(count.names == ["the feature exists", "a second subtest"])
    #expect(count.isExact)
  }

  @Test func aScriptNotFetchedMakesALowerBound() throws {
    let count = try count("example/missing-script.any.js")
    #expect(count.names == ["the only subtest this file can be seen to have"])
    #expect(!count.isExact)
  }

  @Test func aScriptOutsideTheFetchedFoldersMakesALowerBound() throws {
    let file = WPTTestFile(
      path: "example/data.any.js", suiteFolder: Self.suiteFolder, fetchedFolders: ["example"])
    let count = try WPTSubtestCounter().count(file)

    #expect(!count.isExact)
    #expect(count.reasons.contains("did not find common/subset-tests.js"))
  }

  @Test func timersRunByDelayThenInTheOrderTheyWereSet() throws {
    let count = try count("timers/order.window.js")
    #expect(
      count.names == [
        "before every other", "no delay, set first", "sets two more",
        "set by a timer, sooner than what waits", "soon, set first", "soon, set second", "late",
        "set by a timer, last", "never due",
      ])
    #expect(count.isExact)
  }

  @Test func aFileThatSetsThousandsOfTimersIsCounted() throws {
    let count = try count("timers/many.window.js")
    #expect(count.names == ["after thousands of timers"])
  }

  @Test func aLoopOverTheStandInsEndsInALowerBound() throws {
    let count = try count("loops/stand-in-loop.window.js")
    #expect(count.names.contains("before the loop"))
    #expect(!count.isExact)
  }
}
