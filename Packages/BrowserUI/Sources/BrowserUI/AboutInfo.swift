import Foundation

/// What the About window says: the app's name and version, read from the
/// app bundle's information property list.
struct AboutInfo {
  /// The app's name, `Browser` when the bundle does not give one.
  let name: String

  /// "Version 1.2 (34)", or `nil` when the bundle gives no version.
  let version: String?

  init(infoDictionary: [String: Any]) {
    name = infoDictionary["CFBundleName"] as? String ?? "Browser"
    let shortVersion = infoDictionary["CFBundleShortVersionString"] as? String
    let build = infoDictionary["CFBundleVersion"] as? String
    version = shortVersion.map { shortVersion in
      guard let build else { return "Version \(shortVersion)" }

      return "Version \(shortVersion) (\(build))"
    }
  }

  /// The running app's.
  static var main: Self {
    AboutInfo(infoDictionary: Bundle.main.infoDictionary ?? [:])
  }
}
