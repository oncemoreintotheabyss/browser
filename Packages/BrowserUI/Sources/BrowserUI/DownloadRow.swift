import EngineInterface
import SwiftUI

/// One download in the Downloads window: its file name, progress or state,
/// and what can be done with it.
struct DownloadRow: View {
  let download: any Download

  @Environment(\.openURL) private var openURL

  var body: some View {
    let status = DownloadStatus(download)
    HStack {
      VStack(alignment: .leading, spacing: 4) {
        Text(download.fileURL.lastPathComponent)
          .lineLimit(1)
          .truncationMode(.middle)
        if let fractionDone = status.fractionDone {
          ProgressView(value: fractionDone)
        }
        Text(status.text)
          .font(.caption)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
      Spacer()
      actions
    }
    .padding(.vertical, 4)
  }

  @ViewBuilder private var actions: some View {
    switch download.state {
    case .inProgress:
      Button("Cancel", systemImage: "xmark.circle", action: download.cancel)
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
    case .failed, .cancelled:
      // A download from an earlier launch has no page left to retry it.
      if !(download is SavedDownload) {
        Button("Retry", systemImage: "arrow.clockwise.circle", action: download.retry)
          .labelStyle(.iconOnly)
          .buttonStyle(.borderless)
      }
    case .blocked:
      // Fetches it anyway: the user's choice, as browsers offer.
      Button("Keep", action: download.retry)
        .buttonStyle(.borderless)
    case .finished:
      Button("Show in Finder", systemImage: "magnifyingglass.circle", action: showFolder)
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
    }
  }

  /// Opens the folder the file is in. SwiftUI has no way to select the file
  /// itself in Finder; that needs AppKit.
  private func showFolder() {
    openURL(download.fileURL.deletingLastPathComponent())
  }
}
