import HPACK
import Synchronization

@testable import Fetch

/// A fake HTTP/2 server under `HTTP2Connection`, never on the network: an `HTTP1Transport` that
/// reads the client's preface and frames as a server would, decoding header blocks, and hands
/// each frame to the test's `respond`, whose frames it sends back. The test can also push frames
/// at any time, and close.
final class HTTP2TestServer: HTTP1Transport {
  /// What the server has seen and the compression state of both directions.
  struct State {
    var received: [HTTP2Frame] = []
    var requests: [UInt32: [HPACKHeaderField]] = [:]
    var parser = HTTP2FrameParser()
    var decoder = HPACKDecoder()
    var encoder = HPACKEncoder()
    var prefaceLeft = HTTP2Frame.clientPreface.count
    var isClosed = false
  }

  /// Bytes for the client, and the client waiting for them.
  struct Outgoing {
    var pending: [[UInt8]] = []
    var waiter: CheckedContinuation<[UInt8]?, Never>?
    var isFinished = false
  }

  let state = Mutex(State())
  private let outgoing = Mutex(Outgoing())
  private let respond: @Sendable (HTTP2Frame, HTTP2TestServer) -> [HTTP2Frame]

  /// A server that answers each frame with `respond`; by default, nothing.
  init(respond: @escaping @Sendable (HTTP2Frame, HTTP2TestServer) -> [HTTP2Frame] = { _, _ in [] })
  {
    self.respond = respond
  }

  var received: [HTTP2Frame] { state.withLock { $0.received } }

  func request(on streamID: UInt32) -> [String: String] {
    state.withLock { state in
      Dictionary(
        (state.requests[streamID] ?? []).map {
          (String(decoding: $0.name, as: UTF8.self), String(decoding: $0.value, as: UTF8.self))
        },
        uniquingKeysWith: { first, _ in first })
    }
  }

  /// A HEADERS frame with these fields, encoded with the server's encoder.
  func headers(_ streamID: UInt32, _ fields: [(String, String)], isEndStream: Bool = false)
    -> HTTP2Frame
  {
    let block = state.withLock { state in
      state.encoder.encode(fields.map { HPACKHeaderField(name: $0.0, value: $0.1) })
    }
    return .headers(
      streamID: streamID, fragment: block, isEndStream: isEndStream, isEndHeaders: true)
  }

  func push(_ frames: [HTTP2Frame]) {
    for frame in frames { push(bytes: frame.bytes) }
  }

  func push(bytes: [UInt8]) {
    let waiter = outgoing.withLock { outgoing -> CheckedContinuation<[UInt8]?, Never>? in
      guard !outgoing.isFinished else { return nil }
      guard let waiter = outgoing.waiter else {
        outgoing.pending.append(bytes)
        return nil
      }
      outgoing.waiter = nil
      return waiter
    }
    waiter?.resume(returning: bytes)
  }

  /// The server closes the connection: the client reads the end once what is pending is read.
  func closeFromServer() {
    let waiter = outgoing.withLock { outgoing -> CheckedContinuation<[UInt8]?, Never>? in
      outgoing.isFinished = true
      defer { outgoing.waiter = nil }
      return outgoing.waiter
    }
    waiter?.resume(returning: nil)
  }

  func send(_ bytes: [UInt8]) async throws(NetworkError) {
    let frames = try parse(bytes)
    for frame in frames { push(respond(frame, self)) }
  }

  private func parse(_ bytes: [UInt8]) throws(NetworkError) -> [HTTP2Frame] {
    try state.withLock { state throws(NetworkError) in
      guard !state.isClosed else { throw NetworkError(.cancelled, "closed") }
      var bytes = bytes[...]
      let preface = min(state.prefaceLeft, bytes.count)
      state.prefaceLeft -= preface
      bytes = bytes.dropFirst(preface)
      state.parser.append(Array(bytes))
      var frames: [HTTP2Frame] = []
      while let frame = try? state.parser.next() {
        state.received.append(frame)
        if case .headers(let streamID, let fragment, _, _) = frame {
          state.requests[streamID] = try? state.decoder.decode(fragment)
        }
        frames.append(frame)
      }
      return frames
    }
  }

  func receive() async throws(NetworkError) -> [UInt8]? {
    await withCheckedContinuation { continuation in
      let ready = outgoing.withLock { outgoing -> [UInt8]?? in
        if !outgoing.pending.isEmpty { return outgoing.pending.removeFirst() }
        if outgoing.isFinished { return .some(nil) }
        outgoing.waiter = continuation
        return .none
      }
      if let ready { continuation.resume(returning: ready) }
    }
  }

  func close() {
    state.withLock { $0.isClosed = true }
    closeFromServer()
  }
}
