import BrowserData
import Foundation

/// What decides whether a tab shows an article, and which.
struct ReaderState: Equatable, Sendable {
  /// Where a tab is: an engine's page, and the address it shows, which is
  /// `nil` while it shows nothing or a failure.
  struct Place: Equatable, Sendable {
    let page: ObjectIdentifier
    let url: URL?
  }

  let place: Place
  let isLoading: Bool

  /// Whether Reader mode is on for the address.
  let isOn: Bool

  let font: ReaderSettings.Font
}
