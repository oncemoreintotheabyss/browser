import Infra

/// Reads an HTTP/1.1 response message (RFC 9112) as its bytes arrive, a piece at a time: the
/// head, then the body as it comes, framed by `Transfer-Encoding: chunked`, `Content-Length`,
/// or the end of the connection. Interim 1xx responses are skipped; 101 is an error, since no
/// request here asks to upgrade. Whatever the pieces, the events are the same.
///
/// https://www.rfc-editor.org/rfc/rfc9112
struct HTTP1ResponseParser: Sendable {
  enum Event: Sendable {
    /// The status and headers. The response's body is not set.
    case head(Response)
    /// Body bytes, never empty, with any transfer coding removed.
    case body([UInt8])
    /// The message is complete.
    case end
  }

  private enum Stage: Sendable {
    case head
    case noBody
    case lengthBody(remaining: Int)
    case closeBody
    case chunkSize
    case chunkData(remaining: Int)
    case chunkDataEnd
    case trailer(size: Int)
    case done
  }

  /// Whether the request was `HEAD`, whose response has no body whatever its headers say.
  let isHeadRequest: Bool
  let limits: HTTP1Limits

  private var input = HTTP1InputBuffer()
  private var stage = Stage.head
  /// The head being read, from its status line, until its header section is in.
  private var statusLineHead: HTTP1Head?
  private var fieldLines: [[UInt8]] = []
  private var lineEndings = HTTP1LineEndings()
  private var headSize = 0
  private var head: HTTP1Head?
  private var mustClose = false
  private var collected: (response: Response, body: [UInt8])?

  init(isHeadRequest: Bool = false, limits: HTTP1Limits = HTTP1Limits()) {
    self.isHeadRequest = isHeadRequest
    self.limits = limits
  }

  mutating func append(_ bytes: some Sequence<UInt8>) {
    input.append(bytes)
  }

  /// Bytes received and not part of the response read so far.
  var unreadByteCount: Int { input.count }

  /// Whether the connection may carry another request once this response has ended (RFC 9112
  /// section 9.3), as far as the response says.
  var isPersistent: Bool { !mustClose && head?.isPersistent == true }

  /// The next event, or `nil` when more bytes are needed (or the message has ended).
  /// `isEndOfStream` says the connection has closed: no more bytes will come.
  mutating func next(isEndOfStream: Bool) throws(HTTP1Failure) -> Event? {
    while true {
      switch stage {
      case .head:
        guard let head = try readHead(isEndOfStream: isEndOfStream) else { return nil }
        if head.response.status == 101 {
          throw .malformed("101 Switching Protocols, and nothing asked to switch")
        }
        if (100...199).contains(head.response.status) { continue }
        self.head = head
        let framing = try HTTP1BodyFraming.of(head, isHeadRequest: isHeadRequest)
        mustClose = framing.mustClose
        stage = Self.firstBodyStage(framing.framing)
        return .head(head.response)
      case .noBody, .lengthBody(remaining: 0):
        stage = .done
        return .end
      case .lengthBody(let remaining):
        guard let bytes = try take(atMost: remaining, isEndOfStream: isEndOfStream) else {
          return nil
        }
        stage = .lengthBody(remaining: remaining - bytes.count)
        return .body(bytes)
      case .closeBody:
        if !input.isEmpty { return .body(input.take(atMost: input.count)) }
        guard isEndOfStream else { return nil }
        stage = .done
        return .end
      case .chunkSize, .chunkData, .chunkDataEnd, .trailer:
        switch try readChunked(isEndOfStream: isEndOfStream) {
        case .event(let event): return event
        case .advanced: continue
        case .needsBytes: return nil
        }
      case .done:
        return nil
      }
    }
  }

  private static func firstBodyStage(_ framing: HTTP1BodyFraming) -> Stage {
    switch framing {
    case .none: .noBody
    case .length(let length): .lengthBody(remaining: length)
    case .chunked: .chunkSize
    case .untilClose: .closeBody
    }
  }

  /// Collects the events into a whole response, its body as bytes, once the bytes so far hold
  /// all of it.
  mutating func response(isEndOfStream: Bool) throws(HTTP1Failure) -> Response? {
    while let event = try next(isEndOfStream: isEndOfStream) {
      switch event {
      case .head(let response): collected = (response, [])
      case .body(let bytes): collected?.body += bytes
      case .end:
        guard var response = collected?.response else { return nil }
        response.body = .bytes(collected?.body ?? [])
        collected = nil
        return response
      }
    }
    return nil
  }

  /// The head once its empty line has arrived. Empty lines before the status line are skipped
  /// (RFC 9112 section 2.2). A connection that closes right after a whole line ends the head,
  /// as it does in browsers (WPT `fetch/h1-parsing/status-code.window.js`).
  private mutating func readHead(isEndOfStream: Bool) throws(HTTP1Failure) -> HTTP1Head? {
    while let rawLine = try input.takeLineKeepingCR(
      limit: limits.headSize - headSize, what: "the head")
    {
      headSize += rawLine.count + 1
      let line = try lineEndings.content(of: rawLine)
      guard statusLineHead != nil else {
        // The status line is checked as soon as it is in, so what is not HTTP fails early.
        if !line.isEmpty { statusLineHead = try HTTP1Head(statusLine: line) }
        continue
      }
      if !line.isEmpty {
        fieldLines.append(line)
        continue
      }
      return try finishHead()
    }
    guard isEndOfStream else { return nil }
    if statusLineHead != nil, input.isEmpty { return try finishHead() }
    throw .closedEarly(
      statusLineHead == nil && input.isEmpty
        ? "the connection closed without a response"
        : "the connection closed before the headers ended")
  }

  /// The head being read, with its field lines added, and the state for reading the next.
  private mutating func finishHead() throws(HTTP1Failure) -> HTTP1Head? {
    guard var head = statusLineHead else { return nil }
    try head.addFieldLines(fieldLines)
    statusLineHead = nil
    fieldLines = []
    headSize = 0
    lineEndings = HTTP1LineEndings()
    return head
  }

  /// Up to `limit` bytes, or `nil` when none have arrived yet.
  private mutating func take(atMost limit: Int, isEndOfStream: Bool) throws(HTTP1Failure)
    -> [UInt8]?
  {
    if !input.isEmpty { return input.take(atMost: limit) }
    if isEndOfStream { throw .closedEarly("the connection closed before the body ended") }
    return nil
  }

  private enum ChunkStep {
    case event(Event)
    case advanced
    case needsBytes
  }

  /// One step of the chunked transfer coding (RFC 9112 section 7.1).
  private mutating func readChunked(isEndOfStream: Bool) throws(HTTP1Failure) -> ChunkStep {
    switch stage {
    case .chunkSize:
      guard let line = try chunkLine(limit: limits.chunkSizeLine, isEndOfStream) else {
        return .needsBytes
      }
      let size = try ChunkSize.parse(line)
      stage = size == 0 ? .trailer(size: 0) : .chunkData(remaining: size)
      return .advanced
    case .chunkData(let remaining):
      guard let bytes = try take(atMost: remaining, isEndOfStream: isEndOfStream) else {
        return .needsBytes
      }
      let left = remaining - bytes.count
      stage = left == 0 ? .chunkDataEnd : .chunkData(remaining: left)
      return .event(.body(bytes))
    case .chunkDataEnd:
      guard let line = try chunkLine(limit: 1, isEndOfStream) else { return .needsBytes }
      guard line.isEmpty else { throw .malformed("a chunk's data does not end with CRLF") }
      stage = .chunkSize
      return .advanced
    case .trailer(let size):
      // Trailer fields are read and dropped: Fetch has no use for them.
      guard let line = try chunkLine(limit: limits.headSize - size, isEndOfStream) else {
        return .needsBytes
      }
      if line.isEmpty {
        stage = .done
        return .event(.end)
      }
      stage = .trailer(size: size + line.count + 1)
      return .advanced
    default:
      return .needsBytes
    }
  }

  private mutating func chunkLine(limit: Int, _ isEndOfStream: Bool) throws(HTTP1Failure)
    -> [UInt8]?
  {
    if let line = try input.takeLine(limit: limit, what: "a chunk line") { return line }
    if isEndOfStream { throw .closedEarly("the connection closed inside a chunked body") }
    return nil
  }
}

/// `chunk-size [ chunk-ext ]`: hexadecimal digits, then optional whitespace and extensions,
/// which are ignored (RFC 9112 section 7.1.1).
enum ChunkSize {
  static func parse(_ line: [UInt8]) throws(HTTP1Failure) -> Int {
    let digits = line.prefix { isHexDigit($0) }
    let rest = line.dropFirst(digits.count).drop { $0 == 0x20 || $0 == 0x09 }
    guard !digits.isEmpty, rest.isEmpty || rest.first == UInt8(ascii: ";"),
      let size = Int(digits.isomorphicDecoded(), radix: 16)
    else { throw .malformed("a chunk size is not hexadecimal") }
    return size
  }

  private static func isHexDigit(_ byte: UInt8) -> Bool {
    switch byte {
    case UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "A")...UInt8(ascii: "F"),
      UInt8(ascii: "a")...UInt8(ascii: "f"):
      true
    default: false
    }
  }
}
