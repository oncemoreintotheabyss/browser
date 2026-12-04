import Synchronization

/// Idle persistent connections kept for the next request to the same endpoint (RFC 9112
/// section 9.3). A connection idle for longer than `idleTime` is closed rather than reused:
/// servers close idle connections after a while, and a request sent on one they are closing
/// is lost.
///
/// https://www.rfc-editor.org/rfc/rfc9112#section-9.3
final class HTTP1ConnectionPool: Sendable {
  struct Limits: Sendable {
    /// Idle connections kept per endpoint; more are closed. Browsers open at most six
    /// connections to a host.
    var idlePerEndpoint = 6
    var idleTime: Duration = .seconds(30)
  }

  private struct Idle {
    var transport: any HTTP1Transport
    var since: Duration
  }

  let limits: Limits
  private let idle = Mutex<[HTTP1Endpoint: [Idle]]>([:])
  /// The time since some fixed moment: a clock passed in, so tests can move it.
  private let uptime: @Sendable () -> Duration

  init(limits: Limits = Limits(), uptime: (@Sendable () -> Duration)? = nil) {
    self.limits = limits
    if let uptime {
      self.uptime = uptime
    } else {
      let start = ContinuousClock.now
      self.uptime = { ContinuousClock.now - start }
    }
  }

  /// The most recently used idle connection to `endpoint` that has not been idle too long, or
  /// `nil`. It is no longer idle.
  func take(_ endpoint: HTTP1Endpoint) -> (any HTTP1Transport)? {
    let now = uptime()
    let (found, expired) = idle.withLock { idle -> ((any HTTP1Transport)?, [Idle]) in
      let connections = idle[endpoint] ?? []
      let expired = connections.filter { now - $0.since > limits.idleTime }
      var fresh = connections.filter { now - $0.since <= limits.idleTime }
      let found = fresh.popLast()?.transport
      idle[endpoint] = fresh.isEmpty ? nil : fresh
      return (found, expired)
    }
    for connection in expired { connection.transport.close() }
    return found
  }

  /// Keeps `transport` for reuse, or closes it when `endpoint` has enough idle connections.
  func put(_ transport: any HTTP1Transport, for endpoint: HTTP1Endpoint) {
    let now = uptime()
    let isKept = idle.withLock { idle in
      guard (idle[endpoint]?.count ?? 0) < limits.idlePerEndpoint else { return false }
      idle[endpoint, default: []].append(Idle(transport: transport, since: now))
      return true
    }
    if !isKept { transport.close() }
  }

  /// How many idle connections there are to `endpoint`.
  func idleCount(_ endpoint: HTTP1Endpoint) -> Int {
    idle.withLock { $0[endpoint]?.count ?? 0 }
  }
}
