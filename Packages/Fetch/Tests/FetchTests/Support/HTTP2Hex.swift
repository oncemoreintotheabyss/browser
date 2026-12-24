import Foundation

@testable import FetchTestSupport

/// Reads a `.hex` fixture from `Tests/Fixtures/HTTP2/` (or another folder): hex octets separated by white space,
/// and `#` comments to the end of a line.
enum HTTP2Hex {
  static func bytes(_ name: String, folder: String = "HTTP2") throws -> [UInt8] {
    let url = Fixtures.root.appending(path: "\(folder)/\(name).hex")
    let text = try String(contentsOf: url, encoding: .utf8)
    return text.split(separator: "\n")
      .map { $0.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)[0] }
      .flatMap { $0.split(whereSeparator: \.isWhitespace) }
      .compactMap { UInt8($0, radix: 16) }
  }
}
