import EngineInterface
import Foundation
import WebURL

extension SwiftPage {
  /// Shows `html` the way a navigation shows what it fetched.
  func load(html: String, baseURL: URL) {
    guard let url = WebURL(baseURL.absoluteString) else { return refuse(baseURL) }
    startNavigation(to: url, kind: .push) { [fetcher] in
      try await fetcher.resource(html: html, at: url)
    }
  }
}
