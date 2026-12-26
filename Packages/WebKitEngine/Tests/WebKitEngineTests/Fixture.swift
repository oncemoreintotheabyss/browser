import Foundation

/// The HTML files in `Tests/Fixtures/`.
enum Fixture: String {
  case changedByScript = "changed-by-script"
  case find
  case first
  case given
  case icons
  case links
  case media
  case otherMedia = "other-media"
  case second
  case vectorIcon = "vector-icon"

  var title: String {
    switch self {
    case .changedByScript: "Changed by script fixture"
    case .find: "Find fixture"
    case .first: "First fixture"
    case .given: "Given fixture"
    case .icons: "Icons fixture"
    case .links: "Links fixture"
    case .media: "Media fixture"
    case .otherMedia: "Other media fixture"
    case .second: "Second fixture"
    case .vectorIcon: "Vector icon fixture"
    }
  }

  /// A file URL in `Tests/Fixtures/` with no file behind it, for navigations
  /// that must fail without touching the network.
  static var missingURL: URL {
    fixturesFolder.appending(component: "missing.html")
  }

  /// A file in `Tests/Fixtures/` other than a page, such as an icon.
  static func file(named name: String) -> URL {
    fixturesFolder.appending(component: name)
  }

  private static var fixturesFolder: URL {
    URL(filePath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appending(component: "Fixtures")
  }

  var url: URL {
    Self.fixturesFolder.appending(component: "\(rawValue).html")
  }
}
