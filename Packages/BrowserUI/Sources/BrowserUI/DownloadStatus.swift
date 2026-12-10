import EngineInterface
import Foundation

/// What the Downloads window says of a download under its name.
@MainActor
struct DownloadStatus {
  let text: String

  /// How much has arrived, from 0 to 1, while the size is known and the
  /// download is in progress; otherwise `nil`.
  let fractionDone: Double?

  init(_ download: any Download) {
    let received = Self.size(download.bytesReceived)
    switch download.state {
    case .inProgress:
      if let expected = download.expectedBytes, expected > 0 {
        text = "\(received) of \(Self.size(expected))"
        fractionDone = min(1, Double(download.bytesReceived) / Double(expected))
      } else {
        text = received
        fractionDone = nil
      }
    case .finished:
      text = received
      fractionDone = nil
    case .failed(let description):
      text = "Failed: \(description)"
      fractionDone = nil
    case .cancelled:
      text = "Cancelled"
      fractionDone = nil
    case .blocked(let reason):
      text = "Blocked: \(reason)"
      fractionDone = nil
    }
  }

  private static func size(_ bytes: Int64) -> String {
    bytes.formatted(.byteCount(style: .file, spellsOutZero: false))
  }
}
