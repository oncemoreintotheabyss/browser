import Foundation

/// Decides, from one tab's page state as it changes, when a visit goes into
/// history and when a recorded page's title changes.
///
/// A visit is recorded when the page has finished loading a web address or a
/// local file without failing, and that address is not the one this tab
/// recorded last. So a reload, which shows the same address again, is not a
/// new visit; going back to the previous page is. A title that arrives or
/// changes after the visit updates the recorded page.
struct VisitRecorder {
  /// The schemes of places a person visits and may want to go back to, so not
  /// `about:`, `blob:`, or `data:`.
  private static let recordedSchemes: Set<String> = ["file", "http", "https"]

  /// The address of the last visit this tab recorded, or the one it was
  /// restored at, which should not count as a visit when it loads again.
  private(set) var lastRecordedURL: URL?

  private var lastRecordedTitle = ""

  /// - Parameter restoredURL: The address a restored tab is reloading, so
  ///   that relaunching does not record a visit to every restored tab.
  init(restoredURL: URL? = nil) {
    lastRecordedURL = restoredURL
  }

  /// What history should be told about the page now looking like `snapshot`,
  /// if anything.
  mutating func change(for snapshot: PageSnapshot) -> HistoryChange? {
    guard !snapshot.isLoading, !snapshot.hasFailed, let url = snapshot.url else { return nil }
    guard let scheme = url.scheme?.lowercased(), Self.recordedSchemes.contains(scheme) else {
      return nil
    }

    guard url == lastRecordedURL else {
      lastRecordedURL = url
      lastRecordedTitle = snapshot.title
      return .visit(url: url, title: snapshot.title)
    }
    guard !snapshot.title.isEmpty, snapshot.title != lastRecordedTitle else { return nil }

    lastRecordedTitle = snapshot.title
    return .title(snapshot.title, url: url)
  }
}
