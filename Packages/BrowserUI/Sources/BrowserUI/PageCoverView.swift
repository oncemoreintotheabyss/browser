import SwiftUI

/// What a tab shows in place of a page someone flagged: as much of it as
/// ``CoveredPagePicture`` lets through, and the choice to see it or to
/// unflag it.
struct PageCoverView: View {
  let tab: BrowserTabViewModel
  let unflag: () -> Void

  var body: some View {
    CoveredPagePicture(snapshot: hasPicture ? tab.snapshot : nil)
      .background {
        if !hasPicture {
          pageBeingDrawn
        }
      }
      .ignoresSafeArea()
      .overlay { choices }
      // The picture is taken once the page has loaded.
      .task(id: tab.isLoading ? nil : tab.pageURL) {
        guard !tab.isLoading else { return }
        await tab.refreshSnapshot()
      }
  }

  /// Whether the tab's snapshot is of the page being covered.
  private var hasPicture: Bool {
    tab.snapshot != nil && tab.snapshotURL == tab.pageURL
  }

  /// The page itself, out of sight and out of reach behind the cover, only
  /// until its picture is taken: an engine may not draw a page before its
  /// view has a size.
  private var pageBeingDrawn: some View {
    TabPageView(tab: tab)
      .opacity(0)
      .disabled(true)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }

  private var choices: some View {
    VStack(spacing: 12) {
      Image(systemName: PageAction.flag.filledSymbol)
        .font(.largeTitle)
        .foregroundStyle(.red)
        .accessibilityHidden(true)
      Text("You Flagged This Page")
        .font(.headline)
      HStack {
        Button("Show", action: tab.showCoveredPage)
        Button("Unflag", action: unflag)
      }
      .controlSize(.large)
    }
    .padding(24)
    .background(.regularMaterial, in: .rect(cornerRadius: 16))
  }
}
