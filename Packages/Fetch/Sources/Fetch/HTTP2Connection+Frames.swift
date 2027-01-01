import HPACK

extension HTTP2Connection {
  /// Reads frames until the connection ends, handling each.
  func read() async {
    while failure == nil {
      let bytes: [UInt8]?
      do {
        bytes = try await transport.receive()
      } catch {
        fail(error)
        return
      }
      guard let bytes else {
        fail(NetworkError(.connectionLost, "the server closed the HTTP/2 connection"))
        return
      }
      parser.append(bytes)
      do {
        while failure == nil, let frame = try parser.next() { try handle(frame) }
      } catch {
        handle(error)
      }
    }
  }

  /// https://www.rfc-editor.org/rfc/rfc9113#section-6
  func handle(_ frame: HTTP2Frame) throws(HTTP2Error) {
    if let pending = pendingBlock {
      guard case .continuation(let streamID, let fragment, let isEndHeaders) = frame,
        streamID == pending.streamID
      else { throw .connection(.protocolError, "a frame inside a header block") }
      pendingBlock?.fragment += fragment
      if isEndHeaders { try finishBlock() }
      return
    }
    switch frame {
    case .data(let streamID, let data, let isEndStream, let length):
      try receiveData(streamID, data, isEndStream: isEndStream, flowControlledLength: length)
    case .headers(let streamID, let fragment, let isEndStream, let isEndHeaders):
      try requireOpened(streamID)
      pendingBlock = HTTP2PendingBlock(
        streamID: streamID, fragment: fragment, isEndStream: isEndStream)
      if isEndHeaders { try finishBlock() }
    case .continuation:
      throw .connection(.protocolError, "a CONTINUATION frame outside a header block")
    case .resetStream(let streamID, let code):
      try requireOpened(streamID)
      let error = NetworkError(.connectionLost, "the server reset the stream: \(code)")
      finish(streamID, failure: HTTP2StreamFailure(error: error, isRefused: code == .refusedStream))
    case .settings(let settings):
      try apply(settings)
      enqueue(HTTP2Frame.settingsAcknowledgement.bytes)
    case .pushPromise:
      throw .connection(.protocolError, "a PUSH_PROMISE, though push is off")
    case .ping(let opaqueData, let isAcknowledgement):
      if !isAcknowledgement {
        enqueue(HTTP2Frame.ping(opaqueData: opaqueData, isAcknowledgement: true).bytes)
      }
    case .goAway(let lastStreamID, let code, _):
      goAway(lastStreamID: lastStreamID, code: code)
    case .windowUpdate(let streamID, let increment):
      try receiveWindowUpdate(streamID, increment: Int(increment))
    case .priority, .settingsAcknowledgement, .unknown:
      break
    }
  }

  /// A frame on a stream this end has not opened yet is a connection error (section 5.1).
  private func requireOpened(_ streamID: UInt32) throws(HTTP2Error) {
    guard streamID % 2 == 1, streamID < nextStreamID else {
      throw .connection(.protocolError, "a frame on stream \(streamID), which was never opened")
    }
  }

  private func receiveData(
    _ streamID: UInt32, _ data: [UInt8], isEndStream: Bool, flowControlledLength: Int
  ) throws(HTTP2Error) {
    try requireOpened(streamID)
    try consumeReceiveWindows(streamID, flowControlledLength)
    // Padding and frames for streams already gone count against the windows but are never
    // read, so they are acknowledged at once.
    let unread = flowControlledLength - data.count
    acknowledge(unread, on: streams[streamID] == nil ? nil : streamID)
    guard var stream = streams[streamID], stream.failure == nil else {
      acknowledge(data.count, on: nil)
      return
    }
    guard case .success = stream.head, !stream.isRemoteEnded else {
      throw .stream(streamID, .protocolError, "DATA before the response head or after the end")
    }
    if !data.isEmpty { stream.body.append(data) }
    stream.isRemoteEnded = isEndStream
    streams[streamID] = stream
    deliverBody(streamID)
    // An ended stream no longer counts against the limit on streams.
    if isEndStream { wakeWaiters() }
  }

  /// Takes a DATA frame's length from the windows this end offered (RFC 9113 section 6.9.1):
  /// past the connection's is a connection error, past a stream's an error of the stream.
  private func consumeReceiveWindows(_ streamID: UInt32, _ length: Int) throws(HTTP2Error) {
    connectionReceiveWindow -= length
    guard connectionReceiveWindow >= 0 else {
      throw .connection(.flowControlError, "DATA past the connection window")
    }
    guard var stream = streams[streamID] else { return }
    stream.receiveWindow -= length
    streams[streamID] = stream
    guard stream.receiveWindow >= 0 else {
      throw .stream(streamID, .flowControlError, "DATA past the stream window")
    }
  }

  /// A whole header block: a response head, an interim response, or trailers.
  private func finishBlock() throws(HTTP2Error) {
    guard let block = pendingBlock else { return }
    let (streamID, fragment, isEndStream) = (block.streamID, block.fragment, block.isEndStream)
    pendingBlock = nil
    let fields: [HPACKHeaderField]
    do {
      fields = try decoder.decode(fragment)
    } catch {
      throw .connection(.compressionError, "a header block that does not decode: \(error)")
    }
    guard var stream = streams[streamID], stream.failure == nil else { return }
    if case .success = stream.head {
      // Trailers, which Fetch does not expose; they must end the stream (section 8.1).
      guard isEndStream else { throw .stream(streamID, .protocolError, "a second header block") }
      streams[streamID]?.isRemoteEnded = true
      deliverBody(streamID)
      wakeWaiters()
      return
    }
    let response = try HTTP2ResponseHead.response(from: fields, streamID: streamID)
    if (100...199).contains(response.status) {
      guard !isEndStream, response.status != 101 else {
        throw .stream(streamID, .protocolError, "an interim response \(response.status)")
      }
      return
    }
    stream.isRemoteEnded = isEndStream
    stream.head = .success(response)
    let waiter = stream.headWaiter
    stream.headWaiter = nil
    streams[streamID] = stream
    waiter?.resume(returning: response)
    if isEndStream {
      deliverBody(streamID)
      wakeWaiters()
    }
  }

  /// https://www.rfc-editor.org/rfc/rfc9113#section-6.5.2
  private func apply(_ settings: [HTTP2Setting]) throws(HTTP2Error) {
    for setting in settings {
      let value = Int(setting.value)
      switch setting.identifier {
      case .headerTableSize: encoder.setMaximumTableSize(min(value, 4_096))
      case .enablePush:
        guard value == 0 else {
          throw .connection(.protocolError, "SETTINGS_ENABLE_PUSH \(value) from a server")
        }
      case .maxConcurrentStreams: peer.maximumConcurrentStreams = value
      case .initialWindowSize:
        guard value <= Self.maximumWindow else {
          throw .connection(.flowControlError, "a window of \(value)")
        }
        let delta = value - peer.initialWindowSize
        peer.initialWindowSize = value
        for streamID in streams.keys { streams[streamID]?.sendWindow += delta }
      case .maxFrameSize:
        guard (16_384...16_777_215).contains(value) else {
          throw .connection(.protocolError, "a frame size of \(value)")
        }
        peer.maximumFrameSize = value
      default: break
      }
    }
    wakeWaiters()
  }

  private func receiveWindowUpdate(_ streamID: UInt32, increment: Int) throws(HTTP2Error) {
    if streamID == 0 {
      connectionSendWindow += increment
      guard connectionSendWindow <= Self.maximumWindow else {
        throw .connection(.flowControlError, "a connection window past 2^31-1")
      }
    } else if streams[streamID] != nil {
      streams[streamID]?.sendWindow += increment
      if (streams[streamID]?.sendWindow ?? 0) > Self.maximumWindow {
        throw .stream(streamID, .flowControlError, "a stream window past 2^31-1")
      }
    }
    wakeWaiters()
  }

  /// https://www.rfc-editor.org/rfc/rfc9113#section-6.8
  private func goAway(lastStreamID: UInt32, code: HTTP2ErrorCode) {
    goAwayLastStreamID = min(goAwayLastStreamID ?? lastStreamID, lastStreamID)
    let error = NetworkError(.connectionLost, "the server is going away: \(code)")
    for streamID in streams.keys where streamID > lastStreamID {
      finish(streamID, failure: HTTP2StreamFailure(error: error, isRefused: true))
    }
    wakeWaiters()
  }

  /// A connection error closes the connection with GOAWAY; a stream error resets the stream.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9113#section-5.4
  func handle(_ error: HTTP2Error) {
    let networkError = NetworkError(.badServerResponse, "HTTP/2 \(error.code): \(error.message)")
    guard let streamID = error.streamID else {
      enqueue(HTTP2Frame.goAway(lastStreamID: 0, code: error.code, debugData: []).bytes)
      fail(networkError)
      return
    }
    enqueue(HTTP2Frame.resetStream(streamID: streamID, code: error.code).bytes)
    finish(streamID, failure: HTTP2StreamFailure(error: networkError))
  }

  /// Ends the connection: every stream fails, and later requests go elsewhere.
  func fail(_ error: NetworkError) {
    guard failure == nil else { return }
    failure = error
    expiry?.cancel()
    // The server may have processed these requests: whether one is sent again is the
    // client's choice, by its method.
    for streamID in streams.keys {
      finish(streamID, failure: HTTP2StreamFailure(error: error))
    }
    wakeWaiters()
    // The writer closes the transport once what is queued (a GOAWAY) has gone out.
    if !isWriting { transport.close() }
  }

  /// Fails a stream: its waiters hear why, or the next one to ask does, and it stops counting
  /// against the limit.
  func finish(_ streamID: UInt32, failure: HTTP2StreamFailure) {
    guard let stream = streams.removeValue(forKey: streamID) else { return }
    noteIfIdle()
    if let waiter = stream.headWaiter {
      waiter.resume(throwing: failure)
    } else if let waiter = stream.bodyWaiter {
      waiter.resume(throwing: failure.error)
    } else {
      failures[streamID] = failure
    }
    wakeWaiters()
  }
}
