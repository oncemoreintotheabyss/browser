import Foundation

/// The icon image in `Tests/Fixtures/`: a 64 by 64 PNG.
enum SiteIconFixture {
  static let url = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures/icon-64.png")

  static func data() throws -> Data {
    try Data(contentsOf: url)
  }
}
