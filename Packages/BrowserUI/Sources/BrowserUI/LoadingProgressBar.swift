import SwiftUI

/// A thin bar along the top of the page that fills as the page loads and
/// disappears when it is done.
struct LoadingProgressBar: View {
  let progress: Double
  let isLoading: Bool

  var body: some View {
    ProgressView(value: progress)
      .progressViewStyle(.linear)
      .labelsHidden()
      .opacity(isLoading ? 1 : 0)
      .animation(.default, value: isLoading)
      .accessibilityLabel("Page loading progress")
  }
}
