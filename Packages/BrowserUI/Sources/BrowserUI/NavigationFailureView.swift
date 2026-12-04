import EngineInterface
import SwiftUI

/// What a tab shows in place of the page when a navigation fails: what went
/// wrong, the address that failed, and a button to try again.
struct NavigationFailureView: View {
  let failure: NavigationFailure
  let retry: () -> Void

  var body: some View {
    ContentUnavailableView {
      Label(message.headline, systemImage: "exclamationmark.triangle")
    } description: {
      Text(message.explanation)
      if let url = failure.url {
        Text(url.absoluteString)
          .font(.footnote)
          .lineLimit(2)
          .truncationMode(.middle)
          .textSelection(.enabled)
      }
    } actions: {
      Button("Try Again", action: retry)
        .buttonStyle(.borderedProminent)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }

  private var message: NavigationFailureMessage {
    NavigationFailureMessage(failure: failure)
  }
}
