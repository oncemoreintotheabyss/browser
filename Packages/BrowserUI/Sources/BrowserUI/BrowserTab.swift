import EngineInterface
import SwiftUI

/// One tab: its page, or the page's article, under a bar of navigation controls
/// on iOS, and the find bar while it shows.
struct BrowserTab: View {
  let viewModel: BrowserTabViewModel

  /// The engines the tab can switch between. Empty when there is no choice.
  let engineChoices: [any Engine]

  /// Takes the flag off the page, from its cover.
  let unflag: () -> Void

  var body: some View {
    content
      // A click on the page ends editing the address, and still reaches the
      // page.
      .simultaneousGesture(TapGesture().onEnded(viewModel.leaveAddressBar))
      .overlay {
        if viewModel.reader.isNoticeShown {
          NoArticleNotice()
        }
      }
      // On macOS the suggestions open above the address capsule instead.
      #if os(iOS)
        .overlay(alignment: .top) {
          if !viewModel.visibleSuggestions.isEmpty {
            AddressSuggestionList(viewModel: viewModel)
          }
        }
      #endif
      .safeAreaBar(edge: .top) {
        VStack(spacing: 0) {
          #if os(iOS)
            NavigationBar(viewModel: viewModel, engineChoices: engineChoices)
          #endif
          if viewModel.findBar.isShown {
            FindBarView(viewModel: viewModel)
          }
        }
      }
      #if os(macOS)
        // A clear title bar with only the window's buttons, over the page.
        // The title still names the window in the Window menu.
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .toolbar(removing: .title)
        // Outside the find bar, so a page does not move as that comes and
        // goes.
        .onGeometryChange(for: Double.self) { geometry in
          geometry.safeAreaInsets.top
        } action: { inset in
          viewModel.setTopInset(inset)
        }
      #endif
      .navigationTitle(viewModel.title)
  }

  /// The page, the cover over a flagged one, or the reason there is no page
  /// to show.
  @ViewBuilder private var content: some View {
    if let failure = viewModel.navigationFailure {
      NavigationFailureView(failure: failure, retry: viewModel.retryFailedNavigation)
    } else if viewModel.isCovered {
      PageCoverView(tab: viewModel, unflag: unflag)
    } else {
      TabPageView(tab: viewModel)
        #if os(macOS)
          // Runs up under the clear title bar, which shows the page through
          // it as it is, with no fade or blur.
          .ignoresSafeArea(.container)
          .scrollEdgeEffectHidden(true, for: .top)
        #else
          .ignoresSafeArea(.container, edges: .bottom)
        #endif
    }
  }
}
