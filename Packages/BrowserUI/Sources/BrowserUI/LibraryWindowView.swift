import Foundation
import SwiftUI

/// The contents of the bookmarks or the history window: a list whose pages
/// open in a new tab of the browser window last in front, or in a new
/// browser window when none is open.
struct LibraryWindowView<List: View>: View {
  let model: BrowserModel
  @ViewBuilder let list: (@escaping (URL) -> Void) -> List

  @Environment(\.openWindow) private var openWindow

  var body: some View {
    list(open)
      .environment(model.siteIcons)
      .frame(minWidth: 360, idealWidth: 480, minHeight: 320, idealHeight: 560)
  }

  private func open(_ url: URL) {
    guard !model.openInFrontmostWindow(url) else { return }

    openWindow(id: BrowserWindow.sceneID)
  }
}
