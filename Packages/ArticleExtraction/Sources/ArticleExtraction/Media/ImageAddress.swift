import Infra

/// The value of an attribute that may be a picture's address.
struct ImageAddress {
  let text: String

  init?(_ value: String?) {
    guard let text = value?.strippingLeadingAndTrailingASCIIWhitespace(), !text.isEmpty else {
      return nil
    }
    self.text = text
  }

  /// Whether this stands in for a picture that a script loads later: a `data:` address too
  /// short to hold a picture.
  var isPlaceholder: Bool {
    text.asciiLowercased().hasPrefix("data:") && text.utf8.count < Self.shortestPicture
  }

  /// Whether this reads as one address, and not as a size, a list, or JSON.
  var isAddress: Bool {
    !text.contains { $0.isWhitespace || "{}[]\"".contains($0) }
      && (text.contains("/") || hasPictureExtension)
  }

  /// Whether its path ends as picture files do.
  var hasPictureExtension: Bool {
    Self.pictureExtensions.contains { path.hasSuffix(".\($0)") }
  }

  /// The name of the file, to tell whether two addresses are for one picture.
  var fileName: String {
    path.split(separator: "/").last.map(String.init) ?? path
  }

  /// The address without its query and fragment, in lowercase.
  private var path: String {
    text.prefix { $0 != "?" && $0 != "#" }.lowercased()
  }

  private static let pictureExtensions = ["avif", "gif", "jpeg", "jpg", "png", "svg", "webp"]

  /// A transparent pixel or an empty drawing is shorter than this, as a `data:` address.
  private static let shortestPicture = 250
}
