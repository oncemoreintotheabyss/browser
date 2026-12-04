import EngineInterface
import Foundation

/// The parts of a page's state that decide what goes into history, read at
/// one moment.
struct PageSnapshot: Equatable, Sendable {
  let url: URL?
  let title: String
  let isLoading: Bool
  let hasFailed: Bool

  @MainActor
  init(of page: any Page) {
    url = page.currentURL
    title = page.title
    isLoading = page.isLoading
    hasFailed = page.lastNavigationFailure != nil
  }

  init(url: URL?, title: String, isLoading: Bool, hasFailed: Bool) {
    self.url = url
    self.title = title
    self.isLoading = isLoading
    self.hasFailed = hasFailed
  }
}
