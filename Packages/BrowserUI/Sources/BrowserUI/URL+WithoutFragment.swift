import Foundation

extension URL {
  /// The page's address without the `#fragment` that names a place in it,
  /// so that it is the same at every place in the page.
  var withoutFragment: URL {
    guard fragment != nil,
      var components = URLComponents(url: self, resolvingAgainstBaseURL: true)
    else { return self }

    components.fragment = nil
    return components.url ?? self
  }
}
