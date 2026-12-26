import DocumentLoader
import Style

/// Where a text file's text sits in the window: below the title bar, and
/// off the sides. The space is padding inside what scrolls, so the text
/// still scrolls all the way up, under the title bar.
enum TextFilePlace {
  /// The space at the sides and the bottom, and at the top when the title
  /// bar needs less, in the view's points.
  static let margin = 16.0

  /// The style sheet that puts it there, in the page's own units, or nil
  /// for a web page, which has its own layout.
  static func stylesheet(for document: LoadedDocument, in viewport: Viewport) -> Stylesheet? {
    guard document.isTextFile else { return nil }

    let top = max(viewport.topInset, margin) / viewport.zoom
    let side = margin / viewport.zoom
    return Stylesheet(
      parsing: """
        body { margin: 0; padding: \(top)px \(side)px \(side)px; }
        pre { margin: 0; }
        """, origin: .author)
  }
}

extension LoadedDocument {
  /// Whether this is the document DocumentLoader makes for a text file,
  /// one `pre` holding the text, rather than a page's own.
  var isTextFile: Bool {
    !mimeType.isHTML && !mimeType.isXML && !mimeType.isImage
  }
}
