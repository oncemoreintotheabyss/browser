extension HTTP2Connection {
  /// How long a connection is kept with no stream open: Firefox's time
  /// (`network.http.http2.timeout`). It is longer than the HTTP/1.1 pool's, since there is
  /// one connection per endpoint and a reader who follows a link after a minute should not
  /// pay for a new TLS handshake.
  static let defaultIdleTime: Duration = .seconds(170)

  /// Notes that no stream is open, if none is, and starts waiting for the idle time to pass.
  /// The wait does not hold the connection.
  func noteIfIdle() {
    guard failure == nil, streams.isEmpty else { return }
    let now = uptime.now()
    idleSince = now
    guard expiry == nil else { return }
    expiry = Task { [weak self, uptime, idleTime] in
      var next: Duration? = now + idleTime
      while let deadline = next {
        do { try await uptime.sleepUntil(deadline) } catch { return }
        next = await self?.closeIfIdle()
      }
    }
  }

  /// Closes the connection, with a GOAWAY, when it has been idle for its idle time. Returns
  /// when to look again, or nil when there is nothing to wait for: it is closed, or a stream
  /// is open, whose end starts the wait again.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9113#section-9.1
  func closeIfIdle() -> Duration? {
    guard failure == nil, streams.isEmpty, let idleSince else {
      expiry = nil
      return nil
    }
    let deadline = idleSince + idleTime
    guard uptime.now() >= deadline else { return deadline }
    enqueue(HTTP2Frame.goAway(lastStreamID: 0, code: .noError, debugData: []).bytes)
    // A request that comes now is refused, so it goes out on a new connection.
    fail(NetworkError(.connectionLost, "the connection was idle"))
    return nil
  }
}
