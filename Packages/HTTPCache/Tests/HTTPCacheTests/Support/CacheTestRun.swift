import Fetch
import Foundation
import WebURL

@testable import HTTPCache

/// Why a cache test failed: `assert`'s `SetupError` (the test could not be set up) or
/// `AssertionError` (the cache did the wrong thing).
struct CacheTestFailure: Error, CustomStringConvertible {
  var isSetup: Bool
  var message: String

  var description: String { (isSetup ? "Setup: " : "") + message }

  /// `lib/utils.mjs`'s `assert`.
  static func check(_ isSetup: Bool, _ condition: Bool, _ message: @autoclosure () -> String)
    throws(CacheTestFailure)
  {
    if !condition { throw CacheTestFailure(isSetup: isSetup, message: message()) }
  }
}

/// One run of a cache test, a port of `test-engine/client/test.mjs` as a browser runs it
/// (`useBrowserCache`): the requests go through Fetch with a `PrivateCache` in its default
/// cache mode, to upstream's own server in `CacheTestServer`, a pause being three seconds on the test clock.
struct CacheTestRun {
  /// One response as the client got it.
  struct Received {
    var status: Int
    var headerList: HeaderList
    var body: String
  }

  static let pauseSeconds = 3.0
  static let origin = "https://cache-tests.test"

  let test: CacheTest
  let clock = TestClock()
  let server: CacheTestServer
  let fetcher: Fetcher

  init(_ test: CacheTest) throws {
    self.test = test
    server = try CacheTestServer(uuid: test.id, requests: test.requests, clock: clock)
    fetcher = Fetcher(network: server, httpCache: PrivateCache(clock: clock))
  }

  var uuid: String { test.id }

  /// Runs every request and the checks; throws the first failure.
  func run() async throws {
    var responses: [Received] = []
    for (index, config) in test.requests.enumerated() {
      let request = makeRequest(index: index, config: config, previous: responses.last)
      let response = await fetcher.fetch(request)
      if let error = response.networkError {
        throw CacheTestFailure(isSetup: false, message: "TypeError: \(error.message)")
      }
      let body = (try? await response.body?.allBytes()) ?? []
      let received = Received(
        status: response.status, headerList: response.headerList,
        body: String(decoding: body, as: UTF8.self))
      responses.append(received)
      try check(received, config: config, number: index + 1)
      // A stale-while-revalidate response is validated in the background: let that finish,
      // as the time between a browser runner's requests does.
      for _ in 0..<1_000 { await Task.yield() }
      if config.flag("pause_after") { clock.advance(seconds: Self.pauseSeconds) }
    }
    try checkServerRequests(responses, seen: await server.seen())
  }

  /// `fetching.mjs`'s `init` and `makeTestUrl`.
  private func makeRequest(index: Int, config: CacheTestRequest, previous: Received?) -> Request {
    var url = "\(Self.origin)/test/\(uuid)"
    if let filename = config["filename"]?.string { url += "/\(filename)" }
    if let query = config["query_arg"]?.string { url += "?\(query)" }
    var request = Request.navigation(to: WebURL(url)!)
    // The browser runner fetches from a test page, its client.
    request.client = RequestClient(creationURL: WebURL("\(Self.origin)/test/")!)
    request.method = Method(config.method)
    if let body = config["request_body"]?.string { request.body = Array(body.utf8) }
    if let mode = config["cache"]?.string, let cacheMode = CacheMode(rawValue: mode) {
      request.cacheMode = cacheMode
    }
    if config["redirect"]?.string == "manual" { request.redirectMode = .manual }
    for header in config.headers("request_headers") {
      guard let name = header.first?.string else { continue }
      let value = header.count > 1 ? header[1] : .null
      var text = value.text
      if config.flag("magic_ims"), name.lowercased() == "if-modified-since" {
        let serverNow = previous?.headerList.get("Server-Now").flatMap { Int($0) }
        text = CacheTestDates.fixup(
          name: name, value: value, serverNow: serverNow, baseURL: nil, config: config)
      }
      request.headerList.append(name: name, value: text)
    }
    request.headerList.append(name: "Test-Name", value: test.name)
    request.headerList.append(name: "Test-ID", value: test.id)
    request.headerList.append(name: "Req-Num", value: String(index + 1))
    return request
  }
}
