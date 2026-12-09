import HPACK
import QPACK
import os

/// An HTTP/3 connection (RFC 9114) from the client side, over a QUIC connection that agreed on
/// `h3`: a request per bidirectional stream, this end's control stream with its SETTINGS and
/// its QPACK decoder stream, and the server's control and QPACK encoder streams read as they
/// come. QUIC does the flow control; a response body is read from its stream only as fast as
/// it is read, which is the backpressure.
///
/// https://www.rfc-editor.org/rfc/rfc9114
actor HTTP3Connection {
  /// What the connection does, at debug level, for finding out where a connection stops.
  static let logger = Logger(subsystem: "io.github.oncemoreintotheabyss.Fetch", category: "HTTP3")

  /// The dynamic table and blocked streams this end lets the server's QPACK encoder use.
  static let tableCapacity = 4_096
  static let blockedStreams = 16

  let session: any HTTP3Session
  var decoder = QPACKDecoder(
    maximumTableCapacity: tableCapacity, maximumBlockedStreams: blockedStreams)
  let encoder = QPACKEncoder()
  var decoderStream: (any HTTP3Stream)?
  var failure: NetworkError?
  /// The first stream ID the server will not process, once it has sent GOAWAY.
  var goAwayID: UInt64?
  var hasControlStream = false
  var waitingSections: [UInt64: CheckedContinuation<[HPACKHeaderField], any Error>] = [:]
  var unblockedSections: [UInt64: [HPACKHeaderField]] = [:]

  init(session: any HTTP3Session) {
    self.session = session
  }

  /// Opens this end's control stream with its SETTINGS and its QPACK decoder stream, and
  /// starts serving the server's streams.
  func start() async throws(NetworkError) {
    let control = try await session.openUnidirectionalStream()
    let settings = HTTP3Frame.settings([
      HTTP3Setting(
        identifier: HTTP3Setting.qpackMaxTableCapacity, value: UInt64(Self.tableCapacity)),
      HTTP3Setting(
        identifier: HTTP3Setting.qpackBlockedStreams, value: UInt64(Self.blockedStreams)),
    ])
    try await control.send(
      QUICVarint.encode(HTTP3StreamType.control) + settings.bytes, isFinal: false)
    let decoderStream = try await session.openUnidirectionalStream()
    try await decoderStream.send(QUICVarint.encode(HTTP3StreamType.qpackDecoder), isFinal: false)
    self.decoderStream = decoderStream
    Self.logger.debug("started: control stream \(control.id), decoder stream \(decoderStream.id)")
    Task { await self.acceptStreams() }
  }

  /// Whether a new request may start here.
  var isUsable: Bool { failure == nil && goAwayID == nil }

  /// Sends the request on a new stream and returns the response once its head is in.
  func send(_ request: Request) async throws(HTTP2StreamFailure) -> Response {
    guard isUsable else {
      throw HTTP2StreamFailure(
        error: failure ?? NetworkError(.connectionLost, "the server is going away"), isRefused: true
      )
    }
    let stream: any HTTP3Stream
    do {
      stream = try await session.openBidirectionalStream()
      var bytes = HTTP3Frame.headers(encoder.encode(HTTP2RequestHead.fields(for: request))).bytes
      if let body = request.body, !body.isEmpty {
        bytes += HTTP3Frame.data(body, isFrameEnd: true).bytes
      }
      try await stream.send(bytes, isFinal: true)
      Self.logger.debug("stream \(stream.id): request sent, \(bytes.count) octets")
    } catch {
      throw HTTP2StreamFailure(error: error, isRefused: !isUsable)
    }
    let reader = HTTP3ResponseReader(stream: stream, connection: self)
    do {
      var response = try await reader.head()
      response.body = .stream(reader.body)
      return response
    } catch {
      let networkError = error as? NetworkError ?? NetworkError(.other, String(describing: error))
      throw HTTP2StreamFailure(
        error: networkError, isRefused: goAwayID.map { stream.id >= $0 } ?? false)
    }
  }

  /// Decodes a field section from a request stream, waiting while it is blocked on entries the
  /// server's encoder stream has yet to insert.
  func decodeFieldSection(_ block: [UInt8], streamID: UInt64) async throws -> [HPACKHeaderField] {
    let fields: [HPACKHeaderField]?
    do {
      fields = try decoder.decode(block, streamID: streamID)
      Self.logger.debug(
        "stream \(streamID): field section of \(block.count) octets \(fields == nil ? "blocked" : "decoded")"
      )
    } catch {
      fail(.connection(error.code, "QPACK: \(error)"))
      throw NetworkError(.badServerResponse, "HTTP/3 QPACK: \(error)")
    }
    await flushDecoderInstructions()
    if let fields { return fields }
    if let fields = unblockedSections.removeValue(forKey: streamID) { return fields }
    return try await withCheckedThrowingContinuation { waitingSections[streamID] = $0 }
  }

  /// Sends what the QPACK decoder has to say to the server's encoder.
  func flushDecoderInstructions() async {
    let instructions = decoder.takeDecoderStreamInstructions()
    guard !instructions.isEmpty else { return }
    try? await decoderStream?.send(instructions, isFinal: false)
  }

  /// A connection error: the connection closes with its code, and everything waiting fails.
  func fail(_ error: HTTP3Error) {
    guard failure == nil else { return }
    Self.logger.debug("connection error 0x\(String(error.code, radix: 16)): \(error.message)")
    failure = NetworkError(.badServerResponse, "HTTP/3: \(error.message)")
    for waiter in waitingSections.values {
      waiter.resume(throwing: failure ?? NetworkError(.other, ""))
    }
    waitingSections = [:]
    session.close(code: error.code)
  }
}

/// The unidirectional stream types (RFC 9114 section 6.2, RFC 9204 section 4.2).
enum HTTP3StreamType {
  static let control: UInt64 = 0x00
  static let push: UInt64 = 0x01
  static let qpackEncoder: UInt64 = 0x02
  static let qpackDecoder: UInt64 = 0x03
}
