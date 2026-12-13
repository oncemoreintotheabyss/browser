import ConformanceRunner
import Foundation
import HPACK
import Testing

/// http2jp/hpack-test-case: every story of every encoder's folder decoded with one decoder
/// per story, each block compared with its header list. `raw-data` holds lists without blocks
/// and is used by the round-trip test instead.
@Suite struct HPACKTestCaseTests {
  static func folders() throws -> [URL] {
    try FileManager.default.contentsOfDirectory(
      at: try Paths.suite(), includingPropertiesForKeys: [.isDirectoryKey]
    )
    .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
    .filter { !$0.lastPathComponent.hasPrefix(".") && $0.lastPathComponent != "util" }
    .sorted { $0.lastPathComponent < $1.lastPathComponent }
  }

  static func stories(in folder: URL) throws -> [(name: String, story: Story)] {
    try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
      .filter { $0.pathExtension == "json" }
      .sorted { $0.lastPathComponent < $1.lastPathComponent }
      .map { ($0.lastPathComponent, try Story(contentsOf: $0)) }
  }

  /// One row, "hpack-test-case", adding up a result per encoder's folder, under ConformanceRunner's
  /// ratchet with its expected failures in `Tests/ExpectedFailures/hpack-test-case/<folder>.txt`.
  @Test func decodesEveryEncodersBlocks() async throws {
    let folders = try Self.folders().filter { $0.lastPathComponent != "raw-data" }
    #expect(folders.count > 10)
    for folder in folders {
      let ratchet = Ratchet(
        row: ReportRow(
          name: "hpack-test-case", area: .networking, suite: "hpack-test-case",
          path: folder.lastPathComponent))
      var decoded: [String: [Outcome]] = [:]
      try await ratchet.run(StoryBlocks(folder: ratchet.upstream)) { block in
        let story = block.input
        let outcomes = decoded[story.storyName] ?? story.story.decodedOutcomes()
        decoded[story.storyName] = outcomes
        return outcomes[story.seqno]
      }
    }
  }

  /// Every header list of `raw-data`, encoded by this encoder and decoded by this decoder, one
  /// pair per story, comes back the same; with a small table too, so entries are evicted.
  @Test(arguments: [4096, 256])
  func roundTripsTheRawData(tableSize: Int) throws {
    let folder = try Paths.suite().appending(path: "raw-data")
    for (name, story) in try Self.stories(in: folder) {
      var encoder = HPACKEncoder(maximumTableSize: tableSize)
      var decoder = HPACKDecoder(maximumTableSize: tableSize)
      for item in story.cases {
        let block = encoder.encode(item.fields)
        #expect(try decoder.decode(block) == item.fields, "\(name) #\(item.seqno)")
      }
    }
  }
}
