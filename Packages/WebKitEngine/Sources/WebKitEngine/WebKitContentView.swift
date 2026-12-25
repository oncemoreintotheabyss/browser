import SwiftUI
import WebKit

/// WebKit's view of a page, which starts where the page's last view was
/// scrolled.
struct WebKitContentView: View {
  let webPage: WebPage
  let scrollMemory: WebKitScrollMemory

  @State private var position = ScrollPosition()

  /// What WebKit reports of the view's scrolling.
  private struct Place: Hashable {
    let offset: CGPoint
    let size: CGSize
  }

  var body: some View {
    WebView(webPage)
      .webViewScrollPosition($position)
      .webViewOnScrollGeometryChange(for: Place.self) { geometry in
        Place(offset: geometry.contentOffset, size: geometry.containerSize)
      } action: { _, place in
        if let offset = scrollMemory.scrolled(to: place.offset, in: place.size) {
          position.scrollTo(point: offset)
        }
      }
      .onAppear(perform: scrollMemory.viewAppeared)
  }
}
