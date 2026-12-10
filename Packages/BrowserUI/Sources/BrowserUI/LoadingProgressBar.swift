import SwiftUI

/// A thin bar along the top of the page that fills as the page loads and
/// disappears when it is done.
///
/// On macOS the linear `ProgressView` is the system's progress indicator,
/// which animates every change of value on its own. A page's progress drops
/// from the last load's end back to its start as a load begins, and jumps to
/// the end as it finishes. So each load gets an indicator of its own (`id`),
/// which starts where the load starts instead of sliding back, and the bar
/// fades only after `fillTime`, once the indicator has filled.
struct LoadingProgressBar: View {
  let progress: Double
  let isLoading: Bool

  /// How long the indicator takes to fill at the end of a load before the
  /// bar fades.
  static let fillTime = Duration.milliseconds(600)

  @State private var loadNumber = 0
  @State private var isShown = false

  var body: some View {
    ProgressView(value: progress)
      .progressViewStyle(.linear)
      .labelsHidden()
      .id(loadNumber)
      .animation(.default) { bar in
        bar.opacity(isShown ? 1 : 0)
      }
      .onChange(of: isLoading, initial: true) { _, isLoading in
        guard isLoading else { return }
        loadNumber += 1
        isShown = true
      }
      .task(id: isLoading) {
        guard !isLoading else { return }
        try? await Task.sleep(for: Self.fillTime)
        guard !Task.isCancelled else { return }
        isShown = false
      }
      .accessibilityLabel("Page loading progress")
  }
}
