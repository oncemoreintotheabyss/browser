import QPACK

extension HTTP3Connection {
  /// Serves each unidirectional stream the server opens, until the connection ends.
  func acceptStreams() async {
    while let stream = await session.acceptUnidirectionalStream() {
      Task { await self.serve(stream) }
    }
    if failure == nil { failure = NetworkError(.connectionLost, "the HTTP/3 connection ended") }
    for waiter in waitingSections.values {
      waiter.resume(throwing: failure ?? NetworkError(.other, ""))
    }
    waitingSections = [:]
  }

  /// Reads a stream's type and serves it (RFC 9114 section 6.2): the control stream, QPACK's
  /// encoder and decoder streams; a push stream is an error, as this end allows no pushes;
  /// any other type is refused.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9114#section-6.2
  func serve(_ stream: any HTTP3Stream) async {
    var buffer: [UInt8] = []
    var index = 0
    var type: UInt64?
    while type == nil {
      guard let bytes = try? await stream.receive() else { return }
      buffer += bytes
      index = 0
      type = QUICVarint.decode(buffer, at: &index)
    }
    let rest = Array(buffer[index...])
    Self.logger.debug(
      "server stream \(stream.id): type 0x\(String(type ?? 0, radix: 16), privacy: .public)")
    switch type {
    case HTTP3StreamType.control: await serveControl(stream, rest)
    case HTTP3StreamType.qpackEncoder: await serveEncoder(stream, rest)
    case HTTP3StreamType.qpackDecoder: while (try? await stream.receive()) != nil {}
    case HTTP3StreamType.push:
      fail(.connection(HTTP3Error.idError, "a push stream, though no push was allowed"))
    default: stream.reset(code: HTTP3Error.streamCreationError)
    }
  }

  /// The server's control stream: SETTINGS first, then GOAWAY and the like; it must never end.
  private func serveControl(_ stream: any HTTP3Stream, _ first: [UInt8]) async {
    guard !hasControlStream else {
      return fail(.connection(HTTP3Error.streamCreationError, "a second control stream"))
    }
    hasControlStream = true
    var parser = HTTP3FrameParser()
    parser.append(first)
    var hasSettings = false
    while failure == nil {
      do {
        while let frame = try parser.next() {
          Self.logger.debug("control: \(String(describing: frame), privacy: .public)")
          try handleControl(frame, hasSettings: &hasSettings)
        }
        guard let bytes = try await stream.receive() else {
          return fail(.connection(HTTP3Error.closedCriticalStream, "the control stream ended"))
        }
        parser.append(bytes)
      } catch let error as HTTP3Error {
        return fail(error)
      } catch {
        return fail(.connection(HTTP3Error.closedCriticalStream, "the control stream failed"))
      }
    }
  }

  /// https://www.rfc-editor.org/rfc/rfc9114#section-7.2
  private func handleControl(_ frame: HTTP3Frame, hasSettings: inout Bool) throws(HTTP3Error) {
    if !hasSettings {
      guard case .settings = frame else {
        throw .connection(HTTP3Error.missingSettings, "no SETTINGS first")
      }
      hasSettings = true
      return
    }
    switch frame {
    case .goAway(let id):
      goAwayID = min(goAwayID ?? id, id)
    case .settings, .data, .headers, .pushPromise, .maxPushID:
      throw .connection(
        HTTP3Error.frameUnexpected, "a frame that does not belong on the control stream")
    case .cancelPush, .unknown:
      break
    }
  }

  /// The server's QPACK encoder stream: its instructions, which may unblock field sections.
  private func serveEncoder(_ stream: any HTTP3Stream, _ first: [UInt8]) async {
    var bytes: [UInt8]? = first
    while let received = bytes, failure == nil {
      Self.logger.debug("encoder stream: \(received.count) octets")
      do {
        for section in try decoder.receiveEncoderStream(received) {
          if let waiter = waitingSections.removeValue(forKey: section.streamID) {
            waiter.resume(returning: section.fields)
          } else {
            unblockedSections[section.streamID] = section.fields
          }
        }
      } catch {
        return fail(.connection(error.code, "QPACK encoder stream: \(error)"))
      }
      await flushDecoderInstructions()
      bytes = try? await stream.receive()
    }
    if failure == nil {
      fail(.connection(HTTP3Error.closedCriticalStream, "the QPACK encoder stream ended"))
    }
  }
}
