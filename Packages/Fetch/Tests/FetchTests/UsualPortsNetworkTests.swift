import Synchronization
import Testing
import WebSecurity
import WebURL

@testable import Fetch
@testable import WPTPageFetching

/// `Fetcher` sees wptserve on its usual ports, as the page does, and only what goes out on the
/// wire is on the run's (#4215).
@Suite struct UsualPortsNetworkTests {
  /// Answers every request with one response, and keeps the URLs it was asked for.
  final class AnsweringNetwork: HTTPNetwork {
    let response: Response
    let urls = Mutex<[String]>([])

    init(_ headers: [Header] = []) {
      response = Response(status: 200, headerList: HeaderList(headers))
    }

    func send(_ request: Request) async throws -> Response {
      urls.withLock { $0.append(request.currentURL.serialized) }
      return response
    }

    func openWebSocket(_ request: Request) async throws -> Response {
      try await send(request)
    }
  }

  static let ports = [(usual: 8000, run: 50_001), (usual: 8443, run: 50_002)]

  @Test func aRequestGoesOutOnTheRunsPort() async throws {
    let wire = AnsweringNetwork()
    let network = UsualPortsNetwork(network: wire, ports: Self.ports)
    _ = try await network.send(Request(url: WebURL("http://web-platform.test:8000/a?b=8000")!))
    _ = try await network.send(Request(url: WebURL("https://web-platform.test:8443/")!))
    _ = try await network.openWebSocket(Request(url: WebURL("http://web-platform.test:8000/")!))
    _ = try await network.send(Request(url: WebURL("http://web-platform.test:81/")!))

    #expect(
      wire.urls.withLock { $0 } == [
        "http://web-platform.test:50001/a?b=8000",
        "https://web-platform.test:50002/",
        "http://web-platform.test:50001/",
        "http://web-platform.test:81/",
      ])
  }

  @Test func theServersOwnURLsComeBackOnTheUsualPort() async throws {
    let wire = AnsweringNetwork([
      Header(name: "Location", value: "http://web-platform.test:50001/next"),
      Header(name: "Access-Control-Allow-Origin", value: "http://web-platform.test:50001"),
      Header(name: "Access-Control-Allow-Origin", value: "*"),
      Header(name: "X-Port", value: "50001"),
    ])
    let response = try await UsualPortsNetwork(network: wire, ports: Self.ports)
      .send(Request(url: WebURL("http://web-platform.test:8000/")!))

    #expect(
      response.headerList.map(\.value) == [
        "http://web-platform.test:8000/next", "http://web-platform.test:8000", "*", "50001",
      ])
  }

  @Test func aPolicyThatNamesTheUsualPortAllowsARequestToIt() async {
    let wire = AnsweringNetwork()
    let page = WebURL("http://web-platform.test:8000/page.html")!
    var request = Request(url: WebURL("http://www1.web-platform.test:8000/image.png")!)
    request.destination = .image
    request.client = RequestClient(
      creationURL: page,
      cspList: CSPList(
        contentSecurityPolicy: ["img-src http://www1.web-platform.test:8000"],
        contentSecurityPolicyReportOnly: [], responseURL: page))
    let fetcher = Fetcher(network: UsualPortsNetwork(network: wire, ports: Self.ports))

    #expect(await !fetcher.fetch(request).isNetworkError)
    #expect(wire.urls.withLock { $0 } == ["http://www1.web-platform.test:50001/image.png"])
  }
}
