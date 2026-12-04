import Foundation

/// Settings a scripted launch can give on the command line, through the
/// arguments domain of `UserDefaults` (`-HomeURL https://example.org/`).
struct LaunchArguments {
  private let defaults = UserDefaults.standard

  /// The `HomeURL` argument: a home page that wins over the setting, and
  /// stops the last session from being restored.
  var homeURL: URL? {
    defaults.string(forKey: "HomeURL").flatMap(URL.init(string:))
  }
}
