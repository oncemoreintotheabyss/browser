import Fetch
import Foundation
import JavaScriptCore

/// The cache tests' origin server as a network under Fetch: upstream's own
/// `test-engine/server/handle-test.mjs`, run in JavaScriptCore from the script
/// `script/export-cache-tests` makes of it, with the parts of Node it uses from
/// `Tests/Fixtures/cache-tests-node/node-parts.js`. Its time is the test clock's, which its
/// pauses move.
actor CacheTestServer: HTTPNetwork {
  /// What the script's `respond` answers.
  private struct Sent: Decodable {
    var status: Int
    var statusMessage: String
    var headers: [[String]]
    var body: String
    var isDisconnected: Bool
  }

  private struct Received: Encodable {
    var method: String
    var url: String
    var headers: [String: String]
  }

  struct ScriptError: Error, CustomStringConvertible {
    var description: String
  }

  private let uuid: String
  private let context: JSContext

  init(uuid: String, requests: [CacheTestRequest], clock: TestClock) throws {
    guard let context = JSContext() else { throw ScriptError(description: "no JSContext") }
    self.uuid = uuid
    self.context = context
    let now: @convention(block) () -> Double = {
      (clock.now().timeIntervalSince1970 * 1000).rounded(.down)
    }
    let advance: @convention(block) (Double) -> Void = { clock.advance(seconds: $0 / 1000) }
    context.setObject(now, forKeyedSubscript: "now" as NSString)
    context.setObject(advance, forKeyedSubscript: "advance" as NSString)
    for script in ["cache-tests/server.js", "cache-tests-node/node-parts.js"] {
      let source = try String(contentsOf: Fixtures.root.appending(path: script), encoding: .utf8)
      context.evaluateScript(source, withSourceURL: URL(filePath: script))
      try Self.checkException(in: context)
    }
    let data = String(decoding: try JSONEncoder().encode(requests), as: UTF8.self)
    _ = try Self.call("configure", [uuid, data], in: context)
  }

  /// What the server saw, its state for the test, which the checks read afterwards.
  func seen() throws -> [CacheTestSeenRequest] {
    let state = try Self.call("state", [uuid], in: context)
    return try JSONDecoder().decode([CacheTestSeenRequest].self, from: Data(state.utf8))
  }

  func send(_ request: Request) async throws -> Response {
    var target = request.currentURL.path.serialized
    if let query = request.currentURL.query { target += "?" + query }
    let names = Set(request.headerList.map { $0.name.lowercased() })
    let headers = names.map { ($0, request.headerList.get($0) ?? "") }
    let received = Received(
      method: request.method.rawValue, url: target,
      headers: Dictionary(uniqueKeysWithValues: headers))
    let data = String(decoding: try JSONEncoder().encode(received), as: UTF8.self)
    let answer = try Self.call("respond", [uuid, data], in: context)
    let sent = try JSONDecoder().decode(Sent.self, from: Data(answer.utf8))
    if sent.isDisconnected { throw NetworkError(.connectionLost, "the server disconnected") }
    return Response(
      status: sent.status, statusMessage: sent.statusMessage,
      headerList: HeaderList(sent.headers.map { Header(name: $0[0], value: $0[1]) }),
      body: .bytes(Array(sent.body.utf8)))
  }

  /// Calls one of the script's functions, which all answer with a string.
  private static func call(_ function: String, _ arguments: [String], in context: JSContext) throws
    -> String
  {
    let answer = context.objectForKeyedSubscript(function).call(withArguments: arguments)
    try checkException(in: context)
    return answer?.toString() ?? ""
  }

  private static func checkException(in context: JSContext) throws {
    guard let exception = context.exception else { return }
    context.exception = nil
    throw ScriptError(description: exception.toString())
  }
}
