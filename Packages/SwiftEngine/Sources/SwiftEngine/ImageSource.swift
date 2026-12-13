import Fetch
import WebURL

/// What an element asks to load as an image: a URL, and the request its
/// kind of element makes for it.
struct ImageSource: Hashable, Sendable {
  /// The kinds of element whose resource can be an image.
  enum Element: Hashable, Sendable {
    /// An `img`, by its `src`.
    case image
  }

  let url: WebURL
  let element: Element

  /// The request the element makes for `url`, from the document at `documentURL`.
  func request(for documentURL: WebURL) -> Request {
    switch element {
    case .image: Request.image(at: url, for: documentURL)
    }
  }
}
