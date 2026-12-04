import Foundation

/// Settings a scripted launch can give on the command line, through the
/// arguments domain of `UserDefaults` (`-HomeURL https://example.org/`).
struct LaunchArguments {
  /// The store's file name when no `DataStoreName` is given.
  static let defaultDataStoreName = "BrowserData"

  private let defaults = UserDefaults.standard

  /// The `HomeURL` argument: a home page that wins over the setting, and
  /// stops the last session from being restored.
  var homeURL: URL? {
    defaults.string(forKey: "HomeURL").flatMap(URL.init(string:))
  }

  /// The `DataStoreName` argument: the name of the store's file, so a
  /// manual check can use a scratch store (`-DataStoreName Scratch`) and
  /// leave the real one alone. Only letters, digits, and hyphens are taken,
  /// so the name cannot lead out of the store's folder.
  var dataStoreName: String {
    guard let name = defaults.string(forKey: "DataStoreName"), !name.isEmpty,
      name.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") })
    else { return Self.defaultDataStoreName }

    return name
  }
}
