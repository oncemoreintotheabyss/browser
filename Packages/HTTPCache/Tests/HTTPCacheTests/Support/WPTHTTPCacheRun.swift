import Fetch
import Foundation
import WebURL

@testable import HTTPCache

/// One run of a web-platform-tests `fetch/http-cache` test, a port of `http-cache.js`: the
/// page's `fetch()` calls go through Fetch with a `PrivateCache`, to `WPTHTTPCacheServer`, a
/// pause being three seconds on the test clock. Failure messages are upstream's.
struct WPTHTTPCacheRun {
  /// One response as the page got it.
  struct Received {
    var status: Int
    var headerList: HeaderList
    var body: String
  }

  static let pauseSeconds = 3.0

  let test: WPTHTTPCacheTest
  let page: WebURL
  /// The requests with their templates filled in.
  let requests: [CacheTestRequest]
  let uuid = UUID().uuidString.lowercased()
  let clock = TestClock()
  let server: WPTHTTPCacheServer
  let fetcher: Fetcher

  init(_ test: WPTHTTPCacheTest, page: String) {
    self.test = test
    self.page = WebURL(page)!
    requests = test.requests.map(WPTHTTPCacheTemplates.expand)
    server = WPTHTTPCacheServer(uuid: uuid, requests: requests, clock: clock)
    fetcher = Fetcher(network: server, httpCache: PrivateCache(clock: clock))
  }

  /// `makeFetchFunctions` and `runTest`: a fetch for each request not marked `skip`, each
  /// with the data of the request at its own count (upstream's, so a skipped request in the
  /// middle shifts the rest), then the checks of what the server saw.
  func run() async throws(CacheTestFailure) {
    var index = 0
    for position in requests.indices where !requests[position].has("skip") {
      let config = requests[index]
      try await fetchAndCheck(config, number: index + 1)
      index += 1
      // Let a background revalidation finish, as the time between a page's fetches does.
      for _ in 0..<1_000 { await Task.yield() }
      if requests[position].has("pause_after") { clock.advance(seconds: Self.pauseSeconds) }
    }
    try checkRequests(server.seen)
  }

  private func fetchAndCheck(_ config: CacheTestRequest, number: Int) async throws(CacheTestFailure)
  {
    let response = await fetcher.fetch(makeRequest(config))
    if let error = response.networkError {
      // A rejected fetch passes only when an error was expected.
      if config["expected_type"]?.string == "error" { return }
      throw CacheTestFailure(isSetup: false, message: "TypeError: \(error.message)")
    }
    let body = (try? await response.body?.allBytes()) ?? []
    let received = Received(
      status: response.status, headerList: response.headerList,
      body: String(decoding: body, as: UTF8.self))
    try checkResponse(received, config: config, number: number)
    try checkResponseBody(received, config: config)
  }

  /// `makeTestUrl` and `fetchInit`: the request the page's `fetch(url, init)` makes.
  private func makeRequest(_ config: CacheTestRequest) -> Request {
    var arguments = ""
    if let target = config["query_arg"]?.string { arguments += "&target=\(target)" }
    if let parameters = config["url_params"]?.string { arguments += "&\(parameters)" }
    let base = config["base_url"]?.string ?? ""
    let url = WebURL(
      "\(base)resources/http-cache.py?dispatch=test&uuid=\(uuid)\(arguments)", base: page)!
    var request = Request(url: url)
    request.client = RequestClient(creationURL: page)
    request.mode = config["mode"]?.string.flatMap(RequestMode.init(rawValue:)) ?? .cors
    request.credentialsMode =
      config["credentials"]?.string.flatMap(CredentialsMode.init(rawValue:)) ?? .sameOrigin
    request.cacheMode = config["cache"]?.string.flatMap(CacheMode.init(rawValue:)) ?? .default
    request.isUnsafeRequest = true
    request.method = Method(config.method)
    if let body = config["request_body"]?.string { request.body = Array(body.utf8) }
    for header in config.headers("request_headers") {
      guard let name = header.first?.string else { continue }
      request.headerList.append(name: name, value: (header.count > 1 ? header[1] : .null).text)
    }
    request.headerList.append(name: "Test-Name", value: test.name)
    return request
  }
}

extension CacheTestRequest {
  init(members: [String: JSONValue]) {
    self.members = members
  }
}

/// `http-cache.js`'s `templates` and `expandTemplates`: a request naming a template gets each
/// of its members that the request does not have.
enum WPTHTTPCacheTemplates {
  static func dated(_ fields: [(String, Double)]) -> JSONValue {
    .array(fields.map { .array([.string($0.0), .number($0.1)]) })
  }

  static let templates: [String: [String: JSONValue]] = [
    "fresh": ["response_headers": dated([("Expires", 100_000), ("Last-Modified", 0)])],
    "stale": ["response_headers": dated([("Expires", -5_000), ("Last-Modified", -100_000)])],
    "lcl_response": [
      "response_headers": .array([
        .array([.string("Location"), .string("location_target")]),
        .array([.string("Content-Location"), .string("content_location_target")]),
      ])
    ],
    "location": [
      "query_arg": .string("location_target"),
      "response_headers": dated([("Expires", 100_000), ("Last-Modified", 0)]),
    ],
    "content_location": [
      "query_arg": .string("content_location_target"),
      "response_headers": dated([("Expires", 100_000), ("Last-Modified", 0)]),
    ],
  ]

  static func expand(_ request: CacheTestRequest) -> CacheTestRequest {
    guard let name = request["template"]?.string, let template = templates[name] else {
      return request
    }
    return CacheTestRequest(members: request.members.merging(template) { own, _ in own })
  }
}
