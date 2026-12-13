import ConformanceRunner
import Foundation

/// ConformanceRunner's adapter for one encoder's folder of hpack-test-case: every header block
/// of every story, in story and block order, named `<story file> #<seqno>`.
struct StoryBlocks: SuiteAdapter {
  /// One block: its story, decoded as a whole by one decoder, and its place in it.
  struct Block {
    var storyName: String
    var story: Story
    var seqno: Int
  }

  let folder: URL

  func cases() throws -> [TestCase<Block>] {
    try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
      .filter { $0.pathExtension == "json" }
      .sorted { $0.lastPathComponent < $1.lastPathComponent }
      .flatMap { file in
        let story = try Story(contentsOf: file)
        return story.cases.map { item in
          let name = file.lastPathComponent
          return TestCase(
            id: "\(name) #\(item.seqno)",
            input: Block(storyName: name, story: story, seqno: item.seqno))
        }
      }
  }
}
