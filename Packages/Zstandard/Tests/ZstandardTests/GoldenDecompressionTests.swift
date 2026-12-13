import Foundation
import Testing
import Zstandard

/// zstd's own golden files: every frame in `tests/golden-decompression/` must decode, and
/// every one in `tests/golden-decompression-errors/` must be rejected.
@Suite struct GoldenDecompressionTests {
  @Test func decodesEveryGoldenFrame() throws {
    let files = try Fixtures.goldenFiles(in: "golden-decompression")
    #expect(!files.isEmpty)
    for file in files {
      #expect(throws: Never.self, "\(file.lastPathComponent)") {
        try ZstandardDecoder.decompress(Array(try Data(contentsOf: file)))
      }
    }
  }

  @Test func rejectsEveryGoldenError() throws {
    let files = try Fixtures.goldenFiles(in: "golden-decompression-errors")
    #expect(!files.isEmpty)
    for file in files {
      #expect(throws: ZstandardError.self, "\(file.lastPathComponent)") {
        try ZstandardDecoder.decompress(Array(try Data(contentsOf: file)))
      }
    }
  }
}
