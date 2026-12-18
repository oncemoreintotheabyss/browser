import SwiftUI

/// The address field's background, filling from the leading edge as the
/// page loads and clearing when it is done.
///
/// A page's progress drops from the last load's end back to its start as a
/// load begins, and jumps to the end as it finishes. So the fill jumps back
/// instead of sliding (``LoadingFill/animates(to:)``), and clears only after
/// `fillTime`, once it has filled. With Reduce Motion on, the fill does not
/// slide at all; it only fades in and out.
struct AddressLoadingFill: View {
  let progress: Double
  let isLoading: Bool

  /// How long the fill takes to fill at the end of a load before it clears.
  static let fillTime = Duration.milliseconds(600)

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var fill = LoadingFill(progress: 0)
  @State private var isShown = false

  var body: some View {
    GeometryReader { geometry in
      Rectangle()
        .fill(Color.accentColor.opacity(0.2))
        .frame(width: fill.width(in: geometry.size.width))
    }
    .opacity(isShown ? 1 : 0)
    .allowsHitTesting(false)
    .accessibilityElement()
    .accessibilityLabel("Page loading progress")
    .accessibilityValue(Text(fill.fraction, format: .percent.precision(.fractionLength(0))))
    .onChange(of: progress, initial: true) { _, progress in
      grow(to: LoadingFill(progress: progress))
    }
    .onChange(of: isLoading, initial: true) { _, isLoading in
      guard isLoading else { return }
      withAnimation(.default) { isShown = true }
    }
    .task(id: isLoading) {
      guard !isLoading else { return }
      try? await Task.sleep(for: Self.fillTime)
      guard !Task.isCancelled else { return }
      withAnimation(.default) { isShown = false }
    }
  }

  private func grow(to next: LoadingFill) {
    let animation: Animation? = fill.animates(to: next) && !reduceMotion ? .easeOut : nil
    withAnimation(animation) { fill = next }
  }
}
