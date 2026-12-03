import Foundation

/// The HTML files in `Tests/Fixtures/`.
enum Fixture: String {
  case first
  case second

  var title: String {
    switch self {
    case .first: "First fixture"
    case .second: "Second fixture"
    }
  }

  var url: URL {
    URL(filePath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appending(components: "Fixtures", "\(rawValue).html")
  }
}
