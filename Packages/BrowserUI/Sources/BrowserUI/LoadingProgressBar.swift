import SwiftUI

/// A thin bar along the top of the page that fills as the page loads and
/// disappears when it is done.
///
/// Drawn as a tinted rectangle, not a `ProgressView`: the system's linear
/// progress indicator animates every change of value on its own, and the
/// value changes in the same update as `isLoading` when a load starts (from
/// the last load's end back to its start) and when it ends. Animated, the bar
/// slid backwards as it appeared and was part full as it faded. Only the fade
/// is animated here.
struct LoadingProgressBar: View {
  let progress: Double
  let isLoading: Bool

  var body: some View {
    Rectangle()
      .fill(.tint)
      .frame(maxWidth: .infinity)
      .frame(height: 3)
      .scaleEffect(x: min(max(progress, 0), 1), y: 1, anchor: .leading)
      .animation(.default) { bar in
        bar.opacity(isLoading ? 1 : 0)
      }
      .accessibilityElement()
      .accessibilityLabel("Page loading progress")
      .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
  }
}
