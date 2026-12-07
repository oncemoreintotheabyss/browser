import Foundation
import SwiftUI

extension OpenWindowAction {
  /// Shows `url` in a new tab of the browser window last in front and
  /// brings that window forward, or opens a browser window for it when none
  /// is open.
  ///
  /// SwiftUI brings a window forward only by opening the value it presents,
  /// so a window whose scene presents no value stays where it is.
  func openInFrontmostBrowserWindow(_ url: URL, model: BrowserModel) {
    guard let window = model.openInFrontmostWindow(url) else {
      return self(id: BrowserWindow.sceneID)
    }
    guard window.isPresentedByID else { return }

    self(id: BrowserWindow.sceneID, value: window.id)
  }
}
