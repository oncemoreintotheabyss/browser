import DOM
import Infra

/// Where a page keeps a picture's real address for a script to find. HTML has no name for it,
/// so every library has its own; these rules are from the pages looked at.
struct LazyImageAttributes {
  /// The real address, when the attributes have one that `src` has not.
  private(set) var address: String?
  /// The real `srcset`, when the attributes have one.
  private(set) var sourceSet: String?

  init(_ attributes: [Attribute]) {
    let values = attributes.map { (name: $0.localName.asciiLowercased(), value: $0.value) }
    func value(of name: String) -> String? { values.first { $0.name == name }?.value }

    let data = values.filter { $0.name.hasPrefix("data") }
    sourceSet =
      data.first { $0.name.hasSuffix("srcset") && SourceSet(parsing: $0.value).largest != nil }?
      .value

    // The names that mean nothing else are believed even where `src` has a picture, as that
    // is often a blank or blurred one.
    let certain = Self.certainNames.lazy.compactMap { ImageAddress(value(of: $0)) }
    if let first = certain.first(where: \.isAddress) {
      address = first.text
      return
    }
    guard ImageAddress(value(of: "src"))?.isPlaceholder ?? true else { return }
    let possible = data.filter { !$0.name.hasSuffix("srcset") }
    address =
      possible.lazy.compactMap { ImageAddress($0.value) }
      .first { $0.isAddress && $0.hasPictureExtension }?.text
  }

  private static let certainNames = ["data-src", "data-lazy-src", "data-original", "datasrc"]
}
