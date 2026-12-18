import WebURL

@testable import Fetch

/// wptserve as a page expects to see it: `WPTPageFetcher` moves each URL to this run's ports,
/// so the request's origin carries the run's port too. This network writes the `Origin` and
/// `Referer` headers out with wptserve's usual ports, so what the server echoes matches the
/// page's `location`, and reads `Access-Control-Allow-Origin` and `Location` back with the
/// run's, so `Fetcher`'s CORS check compares like with like and a redirect the page built
/// from its own URL reaches this run's server (#1718).
struct UsualPortsNetwork: HTTPNetwork {
  let network: any HTTPNetwork

  /// wptserve's usual ports and this run's, in pairs.
  let ports: [(usual: Int, run: Int)]

  func send(_ request: Request) async throws -> Response {
    var request = request
    request.headerList = HeaderList(
      request.headerList.map { header in
        switch header.name.lowercased() {
        case "origin": moved(header, isOrigin: true, toRun: false)
        case "referer": moved(header, isOrigin: false, toRun: false)
        default: header
        }
      })
    var response = try await network.send(request)
    response.headerList = HeaderList(
      response.headerList.map { header in
        switch header.name.lowercased() {
        case "access-control-allow-origin": moved(header, isOrigin: true, toRun: true)
        case "location": moved(header, isOrigin: false, toRun: true)
        default: header
        }
      })
    return response
  }

  /// `header` with the port moved when it holds a URL, or an origin exactly as serialized; one
  /// holding anything else (`*`, `null`, a malformed origin a test sends on purpose)
  /// unchanged, so the CORS check still sees it as it came. A URL is moved as Fetch parses
  /// it, so a `Location` of `http://:@host` loses its empty userinfo here too.
  private func moved(_ header: Header, isOrigin: Bool, toRun: Bool) -> Header {
    let value = header.value
    guard let url = WebURL(value), !isOrigin || serialized(url, isOrigin: true) == value,
      let port = url.port.map(Int.init),
      let pair = ports.first(where: { (toRun ? $0.usual : $0.run) == port })
    else { return header }
    var moved = url
    moved.attributes.port = String(toRun ? pair.run : pair.usual)
    return Header(name: header.name, value: serialized(moved, isOrigin: isOrigin))
  }

  /// An origin has no path, but WebURL gives a special URL "/".
  private func serialized(_ url: WebURL, isOrigin: Bool) -> String {
    isOrigin ? String(url.serialized.dropLast()) : url.serialized
  }
}
