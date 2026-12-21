import Fetch
import Foundation

/// Prints each transport failure a test page's request meets, with its URL and how long it
/// took, so that a page that fails only under load says why in the run's log (#1983).
/// Failures Fetch decides on (a CORS block, a bad port) are not transport failures and are
/// not printed.
enum WPTNetworkLog {
  /// A request that failed after `seconds`, and whether it goes out again.
  static func failure(
    _ error: any Error, sending request: Request, after seconds: Double, resending: Bool
  ) {
    let what = resending ? "resending" : "failed"
    let sent = "\(request.method.rawValue) \(request.currentURL.serialized)"
    print("wpt network: \(what) \(sent) after \(rounded(seconds)) s: \(describe(error))")
  }

  /// A body that failed after its head.
  static func bodyFailure(_ error: any Error, url: String?) {
    print("wpt network: body failed \(url ?? "(no URL)"): \(describe(error))")
  }

  private static func describe(_ error: any Error) -> String {
    guard let error = error as? NetworkError else { return String(describing: error) }
    return "\(error.kind) \(error.message)"
  }

  private static func rounded(_ seconds: Double) -> String {
    String(format: "%.2f", seconds)
  }
}
