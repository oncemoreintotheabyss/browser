import HPACK

/// An HTTP/2 connection (RFC 9113) from the client side, over a transport that has already
/// agreed on `h2`: many requests at once, each on its own stream, with the server's limits on
/// streams, frame sizes, and flow control kept, and this end's receive windows replenished only
/// as response bodies are read, which is the backpressure. Frames go out in order through one
/// writer; one reader handles what comes in.
///
/// https://www.rfc-editor.org/rfc/rfc9113
actor HTTP2Connection {
  static let defaultWindow = 65_535
  static let maximumWindow = Int(Int32.max)

  let transport: any HTTP1Transport
  /// The stream receive window this end offers, larger than the default 65,535 octets so a
  /// fast server is not held back by round trips.
  let localStreamWindow: Int
  /// The connection receive window this end offers.
  let localConnectionWindow: Int
  var parser = HTTP2FrameParser()
  var encoder = HPACKEncoder()
  var decoder = HPACKDecoder()
  var peer = HTTP2PeerSettings()
  var streams: [UInt32: HTTP2Stream] = [:]
  /// Streams that failed, until their response or body is asked for.
  var failures: [UInt32: HTTP2StreamFailure] = [:]
  var nextStreamID: UInt32 = 1
  var connectionSendWindow = defaultWindow
  var connectionUnacknowledged = 0
  /// How much more DATA the server may send on the connection before this end opens it.
  var connectionReceiveWindow: Int
  /// A header block whose CONTINUATION frames are still to come.
  var pendingBlock: HTTP2PendingBlock?
  /// Set once the connection has failed or the server has said GOAWAY.
  var failure: NetworkError?
  var goAwayLastStreamID: UInt32?
  var slotWaiters: [CheckedContinuation<Void, Never>] = []
  var windowWaiters: [CheckedContinuation<Void, Never>] = []
  let uptime: Uptime
  let idleTime: Duration
  /// When the last stream ended, or the connection started.
  var idleSince: Duration?
  /// Closes the connection once it has been idle for `idleTime`; nil while a stream is open.
  var expiry: Task<Void, Never>?
  private var outbox: [[UInt8]] = []
  var isWriting = false

  init(
    transport: any HTTP1Transport,
    localStreamWindow: Int = 1 << 20,
    localConnectionWindow: Int = 1 << 24,
    uptime: Uptime = .continuous(),
    idleTime: Duration = defaultIdleTime
  ) {
    self.transport = transport
    self.localStreamWindow = localStreamWindow
    self.localConnectionWindow = localConnectionWindow
    connectionReceiveWindow = localConnectionWindow
    self.uptime = uptime
    self.idleTime = idleTime
  }

  /// Sends the connection preface and this end's settings, and starts reading.
  func start() {
    let settings: [HTTP2Setting] = [
      HTTP2Setting(.enablePush, 0),
      HTTP2Setting(.initialWindowSize, UInt32(localStreamWindow)),
    ]
    var preface = HTTP2Frame.clientPreface + HTTP2Frame.settings(settings).bytes
    // A WINDOW_UPDATE of 0 is an error: the connection window starts at the default.
    let increment = localConnectionWindow - Self.defaultWindow
    if increment > 0 {
      preface += HTTP2Frame.windowUpdate(streamID: 0, increment: UInt32(increment)).bytes
    }
    enqueue(preface)
    Task { await self.read() }
    noteIfIdle()
  }

  /// Whether a new request may start here: the connection has not failed and the server has
  /// not said GOAWAY.
  var isUsable: Bool { failure == nil && goAwayLastStreamID == nil }

  /// Sends the request on a new stream and returns the response once its head is in; the body
  /// follows as it is read.
  func send(_ request: Request) async throws(HTTP2StreamFailure) -> Response {
    await waitForSlot()
    if let failure { throw HTTP2StreamFailure(error: failure, isRefused: true) }
    guard goAwayLastStreamID == nil else {
      throw HTTP2StreamFailure(
        error: NetworkError(.connectionLost, "the server is going away"), isRefused: true)
    }
    let streamID = nextStreamID
    nextStreamID += 2
    streams[streamID] = HTTP2Stream(
      sendWindow: peer.initialWindowSize, receiveWindow: localStreamWindow)
    let body = request.body ?? []
    let block = encoder.encode(HTTP2RequestHead.fields(for: request))
    enqueue(headerFrames(streamID, block, isEndStream: body.isEmpty).flatMap(\.bytes))
    if body.isEmpty { streams[streamID]?.isLocalEnded = true }
    await sendBody(body, on: streamID)
    var response = try await head(of: streamID)
    response.body = .stream(HTTP2BodyReader(connection: self, streamID: streamID).stream)
    return response
  }

  /// A header block as HEADERS and CONTINUATION frames no larger than the server allows.
  private func headerFrames(_ streamID: UInt32, _ block: [UInt8], isEndStream: Bool) -> [HTTP2Frame]
  {
    let size = peer.maximumFrameSize
    let pieces = stride(from: 0, to: max(block.count, 1), by: size).map {
      Array(block[$0..<min($0 + size, block.count)])
    }
    return pieces.enumerated().map { offset, piece in
      let isLast = offset == pieces.count - 1
      return offset == 0
        ? .headers(
          streamID: streamID, fragment: piece, isEndStream: isEndStream, isEndHeaders: isLast)
        : .continuation(streamID: streamID, fragment: piece, isEndHeaders: isLast)
    }
  }

  /// Sends the body in DATA frames as the windows allow, the last one ending the stream.
  private func sendBody(_ body: [UInt8], on streamID: UInt32) async {
    var offset = 0
    while offset < body.count {
      guard let stream = streams[streamID], stream.failure == nil, failure == nil else { return }
      let allowed = min(
        peer.maximumFrameSize, connectionSendWindow, stream.sendWindow, body.count - offset)
      guard allowed > 0 else {
        await withCheckedContinuation { windowWaiters.append($0) }
        continue
      }
      let isLast = offset + allowed == body.count
      connectionSendWindow -= allowed
      streams[streamID]?.sendWindow -= allowed
      let data = Array(body[offset..<offset + allowed])
      enqueue(
        HTTP2Frame.data(
          streamID: streamID, data: data, isEndStream: isLast, flowControlledLength: allowed
        ).bytes)
      offset += allowed
      if isLast { streams[streamID]?.isLocalEnded = true }
    }
  }

  /// Waits until the server's limit on concurrent streams leaves room for one more.
  private func waitForSlot() async {
    while failure == nil, streams.values.count(where: \.isActive) >= peer.maximumConcurrentStreams {
      await withCheckedContinuation { slotWaiters.append($0) }
    }
  }

  /// The response head of the stream, once it arrives.
  private func head(of streamID: UInt32) async throws(HTTP2StreamFailure) -> Response {
    do {
      return try await withTaskCancellationHandler {
        try await withCheckedThrowingContinuation { continuation in
          if let failure = failures.removeValue(forKey: streamID) {
            continuation.resume(throwing: failure)
          } else if let head = streams[streamID]?.head {
            continuation.resume(with: head.mapError { $0 as any Error })
          } else {
            streams[streamID]?.headWaiter = continuation
          }
        }
      } onCancel: {
        Task { await self.cancel(streamID) }
      }
    } catch let failure as HTTP2StreamFailure {
      throw failure
    } catch {
      throw HTTP2StreamFailure(error: NetworkError(.cancelled, "the request was cancelled"))
    }
  }

  /// Queues bytes for the writer, which sends them in order.
  func enqueue(_ bytes: [UInt8]) {
    outbox.append(bytes)
    guard !isWriting else { return }
    isWriting = true
    Task { await self.write() }
  }

  private func write() async {
    while !outbox.isEmpty {
      let bytes = outbox.removeFirst()
      do {
        try await transport.send(bytes)
      } catch {
        outbox.removeAll()
        fail(error)
      }
    }
    isWriting = false
    if failure != nil { transport.close() }
  }

  /// Wakes everyone waiting for a slot or a window, to look again.
  func wakeWaiters() {
    let waiters = slotWaiters + windowWaiters
    slotWaiters = []
    windowWaiters = []
    for waiter in waiters { waiter.resume() }
  }
}

/// A header block still being received: its stream, the fragments so far, and whether its
/// HEADERS frame ended the stream.
struct HTTP2PendingBlock {
  var streamID: UInt32
  var fragment: [UInt8]
  var isEndStream: Bool
}

/// The server's settings that this end keeps to (RFC 9113 section 6.5.2), with their initial
/// values.
struct HTTP2PeerSettings {
  var maximumConcurrentStreams = Int.max
  var initialWindowSize = HTTP2Connection.defaultWindow
  var maximumFrameSize = 16_384
}
