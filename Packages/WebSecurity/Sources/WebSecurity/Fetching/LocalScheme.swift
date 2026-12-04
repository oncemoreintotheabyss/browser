import WebURL

/// The Fetch standard's local schemes: "about", "blob", and "data".
///
/// https://fetch.spec.whatwg.org/#local-scheme
enum LocalScheme {
  static func isLocal(_ url: WebURL) -> Bool {
    url.scheme == "about" || url.scheme == "blob" || url.scheme == "data"
  }
}
