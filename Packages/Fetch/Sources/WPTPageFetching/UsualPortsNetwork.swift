import Fetch
import WebURL

/// wptserve on its usual ports, as a page expects to find it, when it really listens on this
/// run's: a request goes out on the run's port, and everything above this network, `Fetcher`'s
/// checks and the page alike, sees the usual one. So a request's origin and referrer are the
/// page's own (#1718), and a policy that names a port matches the requests to it (#4215).
///
/// A URL the server builds from the port it was reached on, in `Location` or
/// `Access-Control-Allow-Origin`, comes back on the usual port too.
struct UsualPortsNetwork: HTTPNetwork {
  let network: any HTTPNetwork

  /// wptserve's usual ports and this run's, in pairs.
  let ports: [(usual: Int, run: Int)]

  func send(_ request: Request) async throws -> Response {
    received(try await network.send(sent(request)))
  }

  func openWebSocket(_ request: Request) async throws -> Response {
    received(try await network.openWebSocket(sent(request)))
  }

  /// `request` on the run's port.
  private func sent(_ request: Request) -> Request {
    var request = request
    request.currentURL = moved(request.currentURL, toRun: true) ?? request.currentURL
    return request
  }

  /// `response` with the server's own URLs on the usual ports, and no URL list: `Fetcher`
  /// fills in that of the request it made, which is on the usual ports already.
  private func received(_ response: Response) -> Response {
    var response = response
    response.urlList = []
    response.headerList = HeaderList(
      response.headerList.map { header in
        switch header.name.lowercased() {
        case "access-control-allow-origin": moved(header, isOrigin: true)
        case "location": moved(header, isOrigin: false)
        default: header
        }
      })
    return response
  }

  /// `header` on the usual port when it holds a URL on the run's, or an origin exactly as
  /// serialized; one holding anything else (`*`, `null`, a malformed origin a test sends on
  /// purpose) unchanged, so the CORS check still sees it as it came.
  private func moved(_ header: Header, isOrigin: Bool) -> Header {
    guard let url = WebURL(header.value),
      !isOrigin || serialized(url, isOrigin: true) == header.value,
      let moved = moved(url, toRun: false)
    else { return header }
    return Header(name: header.name, value: serialized(moved, isOrigin: isOrigin))
  }

  /// `url` with wptserve's usual port moved to this run's, or back; nil when it is on neither.
  private func moved(_ url: WebURL, toRun: Bool) -> WebURL? {
    guard let port = url.port.map(Int.init),
      let pair = ports.first(where: { (toRun ? $0.usual : $0.run) == port })
    else { return nil }
    var moved = url
    moved.attributes.port = String(toRun ? pair.run : pair.usual)
    return moved
  }

  /// An origin has no path, but WebURL gives a special URL "/".
  private func serialized(_ url: WebURL, isOrigin: Bool) -> String {
    isOrigin ? String(url.serialized.dropLast()) : url.serialized
  }
}
