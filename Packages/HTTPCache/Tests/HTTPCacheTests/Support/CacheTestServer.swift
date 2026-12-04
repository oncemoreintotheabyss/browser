import Fetch
import Synchronization

/// The cache tests' origin server, a port of `test-engine/server/handle-test.mjs`, as a fake
/// network under Fetch: each request names its number in `Req-Num`, and the server answers
/// with what that request's data says, dates from the test clock. It keeps what it saw for
/// the checks afterwards.
final class CacheTestServer: HTTPNetwork {
  /// What the server saw of one request: its `serverState` entry.
  struct Seen: Sendable {
    var requestNumber: Int?
    var method: String
    var headerList: HeaderList
    /// The response header fields the checks compare with what the client got.
    var savedHeaders: [(name: String, value: String)]
  }

  private struct State {
    var seen: [Seen] = []
    /// The header fields each request was answered with, by request number, after their
    /// dates were filled in: `handle-test.mjs` rewrites its own data as it serves it.
    var served: [Int: [(name: String, value: String)]] = [:]
  }

  let uuid: String
  let requests: [CacheTestRequest]
  let clock: TestClock
  private let state = Mutex(State())

  init(uuid: String, requests: [CacheTestRequest], clock: TestClock) {
    self.uuid = uuid
    self.requests = requests
    self.clock = clock
  }

  var seen: [Seen] { state.withLock { $0.seen } }

  func send(_ request: Request) async throws -> Response {
    let serverNumber = state.withLock { $0.seen.count + 1 }
    let clientNumber = request.headerList.get("Req-Num").flatMap { Int($0) }
    let number = clientNumber ?? serverNumber
    guard requests.indices.contains(number - 1) else {
      return Response(status: 409, statusMessage: "config not found")
    }
    let config = requests[number - 1]
    if let pause = config["response_pause"]?.int { clock.advance(seconds: Double(pause)) }
    let now = Int(clock.now().timeIntervalSince1970 * 1000)
    let status = self.status(config, number: number, request: request)
    var fields = harnessFields(
      request, serverNumber: serverNumber, clientNumber: clientNumber, now: now)
    let saved = addResponseHeaders(config, to: &fields, now: now)
    if !fields.contains(where: { $0.name.lowercased() == "content-type" }) {
      fields.append(("Content-Type", "text/plain"))
    }
    let numbers = state.withLock { state in
      state.seen.append(
        Seen(
          requestNumber: clientNumber, method: request.method.rawValue,
          headerList: request.headerList, savedHeaders: saved))
      state.served[number] = fields
      return state.seen.map { $0.requestNumber.map(String.init) ?? "NaN" }.joined(separator: " ")
    }
    fields.append(("Request-Numbers", numbers))
    if config.flag("disconnect") { throw NetworkError(.connectionLost, "the server disconnected") }
    let hasBody = status.code != 204 && status.code != 304 && request.method != .head
    let body = hasBody ? Array((config["response_body"]?.string ?? uuid).utf8) : []
    let headerList = HeaderList(fields.map { Header(name: $0.name, value: $0.value) })
    return Response(
      status: status.code, statusMessage: status.message, headerList: headerList, body: .bytes(body)
    )
  }

  /// `response_status`, or 200; for a request expected to be validated, 304 when its
  /// validator matches the one the previous response was served with, else 999.
  private func status(_ config: CacheTestRequest, number: Int, request: Request) -> (
    code: Int, message: String
  ) {
    let given = config["response_status"]?.array ?? []
    var status = (code: given.first?.int ?? 200, message: given.dropFirst().first?.text ?? "OK")
    guard config["expected_type"]?.string?.hasSuffix("validated") == true else { return status }
    let previous = previousHeader(number: number)
    if let lastModified = previous("last-modified"),
      request.headerList.get("If-Modified-Since") == lastModified
    {
      status = (304, "Not Modified")
    }
    if let etag = previous("etag"), request.headerList.get("If-None-Match") == etag {
      status = (304, "Not Modified")
    }
    return status.code == 304 ? status : (999, "304 Not Generated")
  }

  /// `getHeader(previousConfig.response_headers, name)`: the last value, as served if it was.
  private func previousHeader(number: Int) -> (String) -> String? {
    let served = state.withLock { $0.served[number - 1] }
    let data = number >= 2 ? requests[number - 2].headers("response_headers") : []
    return { name in
      if let served { return served.last { $0.name.lowercased() == name }?.value }
      return data.last { $0.first?.string?.lowercased() == name }.map {
        ($0.count > 1 ? $0[1] : .null).text
      }
    }
  }

  private func harnessFields(_ request: Request, serverNumber: Int, clientNumber: Int?, now: Int)
    -> [(name: String, value: String)]
  {
    var target = request.currentURL.path.serialized
    if let query = request.currentURL.query { target += "?" + query }
    return [
      ("Server-Base-Url", target), ("Server-Request-Count", String(serverNumber)),
      ("Client-Request-Count", clientNumber.map(String.init) ?? "NaN"), ("Server-Now", String(now)),
    ]
  }

  /// Adds `response_headers`, filled in, and returns the ones the checks compare: all but
  /// those whose third member is `false`, each with every value it has so far.
  private func addResponseHeaders(
    _ config: CacheTestRequest, to fields: inout [(name: String, value: String)], now: Int
  )
    -> [(name: String, value: String)]
  {
    var saved: [(name: String, value: String)] = []
    let baseURL = fields.first { $0.name == "Server-Base-Url" }?.value
    for header in config.headers("response_headers") {
      guard let name = header.first?.string else { continue }
      let value = CacheTestDates.fixup(
        name: name, value: header.count > 1 ? header[1] : .null, serverNow: now, baseURL: baseURL,
        config: config)
      fields.append((name, value))
      guard header.count < 3 || header[2].bool == true else { continue }
      let all = fields.filter { $0.name.lowercased() == name.lowercased() }.map(\.value)
      saved.removeAll { $0.name.lowercased() == name.lowercased() }
      saved.append((name, all.joined(separator: ", ")))
    }
    return saved
  }
}
