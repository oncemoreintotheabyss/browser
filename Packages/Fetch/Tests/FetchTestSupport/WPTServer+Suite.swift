import Fetch
import WPTPageFetching

extension WPTServer {
  /// A real network to wptserve, trusting the certificate authority in this package's
  /// `Suites/wpt`.
  func network() throws -> NetworkFrameworkHTTP {
    try network(wptFolder: Fixtures.suites.appending(path: "wpt"))
  }
}
