public import EngineInterface
public import Foundation
public import SwiftUI

/// The contents of one browser window: a single tab rendered by the given engine.
///
/// This is the package's root view. The app picks an engine and shows this.
public struct BrowserWindow: View {
  private let engine: any Engine
  private let homeURL: URL?

  /// Made when the window first appears rather than in `init`, so that
  /// SwiftUI re-creating this view's value never makes a second page.
  @State private var tab: BrowserTabViewModel?

  /// - Parameters:
  ///   - engine: The engine that renders this window's tab.
  ///   - homeURL: What to load when the window opens, or `nil` to start empty.
  public init(engine: any Engine, homeURL: URL? = nil) {
    self.engine = engine
    self.homeURL = homeURL
  }

  public var body: some View {
    NavigationStack {
      if let tab {
        BrowserTab(viewModel: tab)
      }
    }
    .onAppear(perform: openTab)
  }

  private func openTab() {
    guard tab == nil else { return }

    let newTab = BrowserTabViewModel(engine: engine)
    if let homeURL {
      newTab.load(homeURL)
    }
    tab = newTab
  }
}
