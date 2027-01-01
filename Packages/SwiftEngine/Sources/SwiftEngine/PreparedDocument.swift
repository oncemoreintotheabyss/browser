import DocumentLoader
import Style

/// A parsed document and what was fetched for it before it is rendered:
/// its author stylesheets, linked and imported ones loaded, in document
/// order, and its images. Kept by the page, so a new viewport renders
/// again without parsing or fetching.
struct PreparedDocument: Sendable {
  let loaded: LoadedDocument
  let stylesheets: [Stylesheet]
  /// The same as they were loaded, for the document's scripts to read its style with.
  let loadedStylesheets: LoadedStylesheets
  var images = PageImages()
  /// Which inline styles apply, from the document's Content Security Policy; nil for all.
  var policy: DocumentInlinePolicy?
  /// What it has fetched, for preparing it again.
  let subresources: KeptSubresources
}
