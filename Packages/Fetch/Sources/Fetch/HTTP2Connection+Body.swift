extension HTTP2Connection {
  /// The next piece of a response body, nil at its end. Reading it opens the windows again.
  func nextBodyPiece(_ streamID: UInt32) async throws -> [UInt8]? {
    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { continuation in
        guard streams[streamID]?.bodyWaiter == nil else {
          continuation.resume(throwing: NetworkError(.other, "the body is read twice at once"))
          return
        }
        if let failure = failures.removeValue(forKey: streamID) {
          continuation.resume(throwing: failure.error)
          return
        }
        // A stream already ended and removed has nothing left.
        guard streams[streamID] != nil else {
          continuation.resume(returning: nil)
          return
        }
        streams[streamID]?.bodyWaiter = continuation
        deliverBody(streamID)
      }
    } onCancel: {
      Task { await self.cancel(streamID) }
    }
  }

  /// Hands a waiting reader the next piece, or the end, when there is one.
  func deliverBody(_ streamID: UInt32) {
    guard var stream = streams[streamID], let waiter = stream.bodyWaiter else { return }
    if !stream.body.isEmpty {
      let piece = stream.body.removeFirst()
      stream.bodyWaiter = nil
      streams[streamID] = stream
      acknowledge(piece.count, on: stream.isRemoteEnded ? nil : streamID)
      waiter.resume(returning: piece)
    } else if stream.isRemoteEnded {
      streams[streamID] = nil
      noteIfIdle()
      wakeWaiters()
      waiter.resume(returning: nil)
    }
  }

  /// Counts octets read (or never to be read) and sends WINDOW_UPDATE for the connection, and
  /// for the stream when it is given, once a quarter of the window has been used.
  func acknowledge(_ count: Int, on streamID: UInt32?) {
    guard count > 0 else { return }
    connectionUnacknowledged += count
    if connectionUnacknowledged >= localConnectionWindow / 4 {
      enqueue(
        HTTP2Frame.windowUpdate(streamID: 0, increment: UInt32(connectionUnacknowledged)).bytes)
      connectionReceiveWindow += connectionUnacknowledged
      connectionUnacknowledged = 0
    }
    guard let streamID, var stream = streams[streamID] else { return }
    stream.unacknowledged += count
    if stream.unacknowledged >= localStreamWindow / 4 {
      enqueue(
        HTTP2Frame.windowUpdate(streamID: streamID, increment: UInt32(stream.unacknowledged)).bytes)
      stream.receiveWindow += stream.unacknowledged
      stream.unacknowledged = 0
    }
    streams[streamID] = stream
  }

  /// Stops a stream this end no longer wants: RST_STREAM with CANCEL.
  /// A failure no one will now ask for is forgotten.
  func cancel(_ streamID: UInt32) {
    failures[streamID] = nil
    guard let stream = streams[streamID] else { return }
    if !(stream.isRemoteEnded && stream.isLocalEnded) {
      enqueue(HTTP2Frame.resetStream(streamID: streamID, code: .cancel).bytes)
    }
    finish(
      streamID,
      failure: HTTP2StreamFailure(error: NetworkError(.cancelled, "the request was cancelled")))
  }
}
