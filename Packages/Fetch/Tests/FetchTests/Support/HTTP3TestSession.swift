import HPACK
import QPACK
import Synchronization

@testable import Fetch

/// One in-memory QUIC stream: what the client sent, and bytes for it to receive.
final class TestHTTP3Stream: HTTP3Stream {
  struct State {
    var sent: [UInt8] = []
    var isSendFinished = false
    var pending: [[UInt8]] = []
    var waiter: CheckedContinuation<[UInt8]?, Never>?
    var isReceiveFinished = false
    var resetCode: UInt64?
  }

  let id: UInt64
  let state = Mutex(State())
  private let onFinish: @Sendable (TestHTTP3Stream) -> Void

  init(id: UInt64, onFinish: @escaping @Sendable (TestHTTP3Stream) -> Void = { _ in }) {
    self.id = id
    self.onFinish = onFinish
  }

  var sent: [UInt8] { state.withLock { $0.sent } }
  var resetCode: UInt64? { state.withLock { $0.resetCode } }

  func send(_ bytes: [UInt8], isFinal: Bool) async throws(NetworkError) {
    state.withLock { state in
      state.sent += bytes
      state.isSendFinished = isFinal
    }
    if isFinal { onFinish(self) }
  }

  func receive() async throws(NetworkError) -> [UInt8]? {
    await withCheckedContinuation { continuation in
      let ready = state.withLock { state -> [UInt8]?? in
        if !state.pending.isEmpty { return state.pending.removeFirst() }
        if state.isReceiveFinished { return .some(nil) }
        state.waiter = continuation
        return .none
      }
      if let ready { continuation.resume(returning: ready) }
    }
  }

  /// Bytes from the server; `isFinal` ends its side after them.
  func deliver(_ bytes: [UInt8], isFinal: Bool = false) {
    let waiters = state.withLock { state -> [(CheckedContinuation<[UInt8]?, Never>, [UInt8]?)] in
      var resumed: [(CheckedContinuation<[UInt8]?, Never>, [UInt8]?)] = []
      if !bytes.isEmpty { state.pending.append(bytes) }
      if isFinal { state.isReceiveFinished = true }
      if let waiter = state.waiter, !state.pending.isEmpty || state.isReceiveFinished {
        state.waiter = nil
        resumed.append((waiter, state.pending.isEmpty ? nil : state.pending.removeFirst()))
      }
      return resumed
    }
    for (waiter, value) in waiters { waiter.resume(returning: value) }
  }

  func reset(code: UInt64) {
    state.withLock { $0.resetCode = code }
    deliver([], isFinal: true)
  }
}

/// A fake QUIC connection under `HTTP3Connection`, with a scripted HTTP/3 server: each request
/// stream, once the client finishes it, is answered by `respond` with the request's fields.
final class HTTP3TestSession: HTTP3Session {
  struct State {
    var nextBidirectional: UInt64 = 0
    var nextUnidirectional: UInt64 = 2
    var clientStreams: [TestHTTP3Stream] = []
    var serverStreams: [TestHTTP3Stream] = []
    var acceptedCount = 0
    var acceptWaiter: CheckedContinuation<(any HTTP3Stream)?, Never>?
    var isClosed = false
    var closeCode: UInt64?
  }

  let state = Mutex(State())
  let respond: @Sendable (_ fields: [String: String], _ stream: TestHTTP3Stream) -> Void

  init(
    respond: @escaping @Sendable (_ fields: [String: String], _ stream: TestHTTP3Stream) -> Void = {
      _, _ in
    }
  ) {
    self.respond = respond
  }

  var closeCode: UInt64? { state.withLock { $0.closeCode } }
  var clientStreams: [TestHTTP3Stream] { state.withLock { $0.clientStreams } }

  /// The client's unidirectional stream of a type: control 0, QPACK decoder 3.
  func clientStream(type: UInt8) -> TestHTTP3Stream? {
    clientStreams.first { $0.id % 4 == 2 && $0.sent.first == type }
  }

  func openBidirectionalStream() async throws(NetworkError) -> any HTTP3Stream {
    let id = state.withLock { state in
      defer { state.nextBidirectional += 4 }
      return state.nextBidirectional
    }
    let stream = TestHTTP3Stream(id: id) { [respond] stream in
      respond(Self.requestFields(stream.sent), stream)
    }
    state.withLock { $0.clientStreams.append(stream) }
    return stream
  }

  func openUnidirectionalStream() async throws(NetworkError) -> any HTTP3Stream {
    let id = state.withLock { state in
      defer { state.nextUnidirectional += 4 }
      return state.nextUnidirectional
    }
    let stream = TestHTTP3Stream(id: id)
    state.withLock { $0.clientStreams.append(stream) }
    return stream
  }

  /// Opens a server stream that the client accepts, starting with `bytes`.
  @discardableResult
  func openServerStream(_ bytes: [UInt8]) -> TestHTTP3Stream {
    let stream = TestHTTP3Stream(id: 3 + 4 * UInt64(state.withLock { $0.serverStreams.count }))
    stream.deliver(bytes)
    let waiter = state.withLock { state -> CheckedContinuation<(any HTTP3Stream)?, Never>? in
      state.serverStreams.append(stream)
      guard let waiter = state.acceptWaiter else { return nil }
      // The waiting client takes this stream, so it counts as accepted.
      state.acceptWaiter = nil
      state.acceptedCount += 1
      return waiter
    }
    waiter?.resume(returning: stream)
    return stream
  }

  func acceptUnidirectionalStream() async -> (any HTTP3Stream)? {
    await withCheckedContinuation { continuation in
      let ready = state.withLock { state -> (any HTTP3Stream)?? in
        if state.acceptedCount < state.serverStreams.count {
          state.acceptedCount += 1
          return .some(state.serverStreams[state.acceptedCount - 1])
        }
        if state.isClosed { return .some(nil) }
        state.acceptWaiter = continuation
        return .none
      }
      if let ready { continuation.resume(returning: ready) }
    }
  }

  func close(code: UInt64) {
    let waiter = state.withLock { state -> CheckedContinuation<(any HTTP3Stream)?, Never>? in
      state.isClosed = true
      state.closeCode = state.closeCode ?? code
      defer { state.acceptWaiter = nil }
      return state.acceptWaiter
    }
    waiter?.resume(returning: nil)
  }

  /// The fields of the HEADERS frame a request stream starts with, decoded without a table.
  static func requestFields(_ bytes: [UInt8]) -> [String: String] {
    var parser = HTTP3FrameParser()
    parser.append(bytes)
    var decoder = QPACKDecoder()
    guard case .headers(let block) = try? parser.next(),
      let fields = try? decoder.decode(block, streamID: 0)
    else { return [:] }
    return Dictionary(
      fields.map {
        (String(decoding: $0.name, as: UTF8.self), String(decoding: $0.value, as: UTF8.self))
      },
      uniquingKeysWith: { first, _ in first })
  }

  /// A response: HEADERS with these fields (static-table QPACK), then DATA.
  static func response(_ fields: [(String, String)], body: String) -> [UInt8] {
    let block = QPACKEncoder().encode(fields.map { HPACKHeaderField(name: $0.0, value: $0.1) })
    return HTTP3Frame.headers(block).bytes
      + (body.isEmpty ? [] : HTTP3Frame.data(Array(body.utf8), isFrameEnd: true).bytes)
  }

  /// The server's control stream: its type and SETTINGS.
  static let controlStream: [UInt8] = [0x00] + HTTP3Frame.settings([]).bytes
}
