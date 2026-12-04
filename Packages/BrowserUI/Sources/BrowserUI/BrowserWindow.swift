public import BrowserData
public import EngineInterface
public import Foundation
public import SwiftUI

/// The contents of one browser window: a bar of tabs, and the selected tab.
///
/// This is the package's root view. The app hands it the engines it has, and
/// shows one of these per window.
public struct BrowserWindow: View {
  private let engines: [any Engine]
  private let homeURL: URL?
  private let searchProvider: SearchProvider

  /// Made when the window first appears rather than in `init`, so that
  /// SwiftUI re-creating this view's value never makes a second set of tabs.
  @State private var viewModel: BrowserWindowViewModel?

  @Environment(\.dismiss) private var dismiss
  @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows

  /// - Parameters:
  ///   - engines: The engines a tab can be rendered with. The first is the
  ///     default; with more than one, the window offers the choice per tab.
  ///   - homeURL: What the window's first tab loads, or `nil` to start empty.
  ///   - searchProvider: Where address bar text that is not an address is sent.
  public init(
    engines: [any Engine],
    homeURL: URL? = nil,
    searchProvider: SearchProvider = .duckDuckGo
  ) {
    self.engines = engines
    self.homeURL = homeURL
    self.searchProvider = searchProvider
  }

  public var body: some View {
    Group {
      if let viewModel {
        selectedTab(of: viewModel)
          .safeAreaBar(edge: .top) {
            TabBar(viewModel: viewModel)
          }
          .focusedSceneValue(viewModel)
          .onChange(of: viewModel.hasNoTabsLeft, closeWhenNoTabsAreLeft)
      } else {
        Color.clear
      }
    }
    .onAppear(perform: openFirstTab)
  }

  /// The selected tab. Each tab is a distinct view, so that one tab's focus
  /// and text selection never carry over to another.
  @ViewBuilder
  private func selectedTab(of viewModel: BrowserWindowViewModel) -> some View {
    if let tab = viewModel.selectedTab {
      BrowserTab(
        viewModel: tab,
        engineChoices: viewModel.offersEngineChoice ? viewModel.engines : []
      )
      .id(tab.id)
    } else {
      Color.clear
    }
  }

  private func openFirstTab() {
    guard viewModel == nil else { return }

    let newViewModel = BrowserWindowViewModel(engines: engines, searchProvider: searchProvider)
    newViewModel.openTab(loading: homeURL)
    viewModel = newViewModel
  }

  /// Closing the last tab closes the window. Where a window cannot be
  /// closed, as on an iPhone, it gets a new empty tab instead.
  private func closeWhenNoTabsAreLeft() {
    guard let viewModel, viewModel.hasNoTabsLeft else { return }
    guard supportsMultipleWindows else {
      viewModel.openTab()
      return
    }

    dismiss()
  }
}
