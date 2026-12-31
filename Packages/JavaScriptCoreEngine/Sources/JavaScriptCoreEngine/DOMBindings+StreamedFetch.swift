import JavaScriptCore
import ScriptEngineInterface

/// Native functions behind the streamed response bodies of `fetch()` and `XMLHttpRequest`,
/// and their aborts: the page's ``ResourceFetching`` answers with the head, the binding
/// scripts read the body a piece at a time (`Bindings/Fetch.js` as the response's stream
/// pulls), and an abort cancels the fetch or its body. A fetch
/// and its body share one ID; a piece of bytes crosses as a byte string.
///
/// https://fetch.spec.whatwg.org/#fetch-method
extension DOMBindings {
  func installStreamedFetchFunctions() {
    // `fetchStreaming(fields, headers, body, answer)`: the request as
    // `fetchSynchronously` takes it.
    // `answer` gets the fetch's ID, then the type, status, status text, headers, and URL
    // list, or nothing more for a network error. Returns the ID, for `cancelFetch`; the
    // page may answer before then.
    define("fetchStreaming") { [unowned self] arguments in
      guard let fetcher = self.host.fetcher, arguments.values.count > 3 else { return .nothing }
      let answer = arguments.values[3]
      let fetches = self.streamedFetches
      let id = fetches.nextID()
      let fetch = fetcher.fetchStreaming(self.request(arguments)) { [weak self] response in
        fetches.answered(id, body: response?.body)
        let head = response.map { Self.headArguments($0.head) } ?? []
        self?.callFromHost(answer, withArguments: [id] + head)
      }
      fetches.keep(fetch, as: id)
      return .number(id)
    }
    // `readBody(id, answer)`: `answer` gets "bytes" and the bytes, "end", or "failure".
    define("readBody") { [unowned self] arguments in
      guard arguments.values.count > 1 else { return .nothing }
      let answer = arguments.values[1]
      self.streamedFetches.read(Int(arguments.values[0].toInt32())) { [weak self] piece in
        self?.callFromHost(answer, withArguments: Self.pieceArguments(piece))
      }
      return .nothing
    }
    // `cancelFetch(id)`: aborts the fetch, or cancels its body once it has answered.
    define("cancelFetch") { [unowned self] arguments in
      guard let id = arguments.values.first else { return .nothing }
      self.streamedFetches.cancel(Int(id.toInt32()))
      return .nothing
    }
  }

  private static func headArguments(_ head: ResourceResponse) -> [Any] {
    [
      head.type, head.status, head.statusText, head.headers.flatMap { [$0.name, $0.value] },
      head.urlList,
    ]
  }

  private static func pieceArguments(_ piece: ResourceBodyPiece) -> [Any] {
    switch piece {
    case .bytes(let bytes): ["bytes", ByteString.string(of: bytes)]
    case .end: ["end"]
    case .failure: ["failure"]
    }
  }
}
