import DocumentLoader
import Style

/// A parsed document and what was fetched for it before it is rendered:
/// its author stylesheets, linked and imported ones loaded, in document
/// order, and its images. Kept by the page, so a new viewport renders
/// again without parsing or fetching.
struct PreparedDocument: Sendable {
  let loaded: LoadedDocument
  let stylesheets: [Stylesheet]
  var images = PageImages()
}
