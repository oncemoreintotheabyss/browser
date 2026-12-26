import Foundation

/// The HTML pages in `Tests/Fixtures/` a fake page gives as its own.
enum PageFixture: String {
  case article
  case noArticle = "no-article"

  var html: String {
    get throws {
      let folder = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appending(path: "Fixtures")
      return try String(contentsOf: folder.appending(path: "\(rawValue).html"), encoding: .utf8)
    }
  }
}
