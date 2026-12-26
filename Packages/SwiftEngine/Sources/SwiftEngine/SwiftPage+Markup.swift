import DocumentLoader

extension SwiftPage {
  /// The shown document serialized, off the main actor.
  func markup() async -> String? {
    guard let loaded = document?.loaded, loaded.isHTMLPage else { return nil }

    return await Self.markup(of: loaded)
  }

  /// `noscript` elements were parsed with scripting on, so they hold text.
  @concurrent
  private static func markup(of loaded: LoadedDocument) async -> String {
    loaded.tree.serializeHTML(of: loaded.document, isScriptingEnabled: true)
  }
}

extension LoadedDocument {
  /// Whether this is a web page, rather than a document made to show an
  /// image or a text file, or XML other than XHTML.
  fileprivate var isHTMLPage: Bool {
    mimeType.isHTML || mimeType.essence == "application/xhtml+xml"
  }
}
