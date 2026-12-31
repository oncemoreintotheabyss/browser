import Synchronization

/// The connections open to each endpoint: at most `openPerEndpoint` at once, in use or idle,
/// and the idle persistent ones kept for the next request to the same endpoint (RFC 9112
/// section 9.3). A connection is closed once it has been idle for `idleTime`: servers close idle
/// connections after a while, and a request sent on one they are closing is lost. The pool
/// closes it then, whether or not another request comes, since each open connection keeps a
/// socket and most endpoints of a page are never asked again.
///
/// A request that needs a new connection when the endpoint has as many as it may waits, in
/// order, until one closes. While requests wait, a connection whose response is done is closed
/// rather than kept idle, so the slot passes to the next one.
///
/// https://www.rfc-editor.org/rfc/rfc9112#section-9.3
final class HTTP1ConnectionPool: Sendable {
  struct Limits: Sendable {
    /// Idle connections kept per endpoint; more are closed.
    var idlePerEndpoint = 6
    var idleTime: Duration = .seconds(30)
    /// Connections open to one endpoint at once, as browsers open at most six to a host.
    var openPerEndpoint = 6
  }

  private struct Idle {
    var transport: any HTTP1Transport
    var since: Duration
  }

  private struct Waiter {
    var id: Int
    var continuation: CheckedContinuation<Bool, Never>
  }

  private struct State {
    var idle: [HTTP1Endpoint: [Idle]] = [:]
    var open: [HTTP1Endpoint: Int] = [:]
    var waiters: [HTTP1Endpoint: [Waiter]] = [:]
    var nextWaiterID = 0
    /// Closes the idle connections as their time passes; nil while there are none.
    var expiry: Task<Void, Never>?
  }

  let limits: Limits
  private let state = Mutex(State())
  private let uptime: Uptime

  init(limits: Limits = Limits(), uptime: Uptime = .continuous()) {
    self.limits = limits
    self.uptime = uptime
  }

  /// Closes the idle connections: nothing can use them now, and Network.framework keeps a
  /// connection open until it is cancelled. (A pooled connection does not hold the pool, so
  /// one no network holds goes away.)
  deinit {
    let (connections, expiry) = state.withLock { ($0.idle.values.flatMap(\.self), $0.expiry) }
    expiry?.cancel()
    for connection in connections {
      connection.transport.close()
    }
  }

  /// The most recently used idle connection to `endpoint` that has not been idle too long, or
  /// `nil`. It is no longer idle.
  func take(_ endpoint: HTTP1Endpoint) -> (any HTTP1Transport)? {
    let now = uptime.now()
    let (found, expired) = state.withLock { state -> ((any HTTP1Transport)?, [Idle]) in
      let connections = state.idle[endpoint] ?? []
      let expired = connections.filter { now - $0.since >= limits.idleTime }
      var fresh = connections.filter { now - $0.since < limits.idleTime }
      let found = fresh.popLast()?.transport
      state.idle[endpoint] = fresh.isEmpty ? nil : fresh
      return (found, expired)
    }
    for connection in expired { connection.transport.close() }
    return found
  }

  /// Keeps `transport` for reuse, or closes it when `endpoint` has enough idle connections or
  /// requests are waiting for a connection to it.
  func put(_ transport: any HTTP1Transport, for endpoint: HTTP1Endpoint) {
    let now = uptime.now()
    let isKept = state.withLock { state in
      guard (state.idle[endpoint]?.count ?? 0) < limits.idlePerEndpoint,
        state.waiters[endpoint] == nil
      else { return false }
      state.idle[endpoint, default: []].append(Idle(transport: transport, since: now))
      if state.expiry == nil { state.expiry = expireIdle(after: now + limits.idleTime) }
      return true
    }
    if !isKept { transport.close() }
  }

  /// Closes idle connections as their time passes, the first at `deadline`, until none is left.
  /// It does not hold the pool, so that a pool no network holds goes away.
  private func expireIdle(after deadline: Duration) -> Task<Void, Never> {
    Task { [weak self, uptime] in
      var next: Duration? = deadline
      while let deadline = next {
        do { try await uptime.sleepUntil(deadline) } catch { return }
        next = self?.closeExpired()
      }
    }
  }

  /// Closes the connections that have been idle for `idleTime`, and returns when the next one
  /// will have been, or nil when none is idle.
  private func closeExpired() -> Duration? {
    let now = uptime.now()
    let (expired, next) = state.withLock { state -> ([Idle], Duration?) in
      let expired = state.idle.values.joined().filter { now - $0.since >= limits.idleTime }
      state.idle = state.idle.compactMapValues { connections in
        let fresh = connections.filter { now - $0.since < limits.idleTime }
        return fresh.isEmpty ? nil : fresh
      }
      let oldest = state.idle.values.joined().map(\.since).min()
      if oldest == nil { state.expiry = nil }
      return (expired, oldest.map { $0 + limits.idleTime })
    }
    for connection in expired { connection.transport.close() }
    return next
  }

  /// Opens a new connection to `endpoint` with `connector` once there is room for one,
  /// closing the oldest idle connection to it to make room. The connection gives its slot
  /// back when it is closed. Throws `cancelled` when the task is cancelled while it waits.
  func open(
    _ endpoint: HTTP1Endpoint,
    with connector: any HTTP1Connector
  ) async throws(NetworkError) -> any HTTP1Transport {
    try await acquire(endpoint)
    do {
      let transport = try await connector.connect(to: endpoint)
      return PooledTransport(transport) { [weak self] in self?.release(endpoint) }
    } catch {
      release(endpoint)
      throw error
    }
  }

  /// Takes a connection opened outside the pool, such as one whose server chose `http/1.1` by
  /// ALPN, as an idle one when `endpoint` has room for another and no request waits; closes it
  /// otherwise. Like a connection the pool opened, it gives its slot back when it is closed.
  func adopt(_ transport: any HTTP1Transport, for endpoint: HTTP1Endpoint) {
    let hasRoom = state.withLock { state in
      guard state.open[endpoint, default: 0] < limits.openPerEndpoint,
        state.waiters[endpoint] == nil
      else { return false }
      state.open[endpoint, default: 0] += 1
      return true
    }
    guard hasRoom else {
      transport.close()
      return
    }
    put(PooledTransport(transport) { [weak self] in self?.release(endpoint) }, for: endpoint)
  }

  /// How many idle connections there are to `endpoint`.
  func idleCount(_ endpoint: HTTP1Endpoint) -> Int {
    state.withLock { $0.idle[endpoint]?.count ?? 0 }
  }

  /// How many connections are open to `endpoint`, in use or idle.
  func openCount(_ endpoint: HTTP1Endpoint) -> Int {
    state.withLock { $0.open[endpoint] ?? 0 }
  }

  /// How many requests are waiting for a connection to `endpoint`.
  func waitingCount(_ endpoint: HTTP1Endpoint) -> Int {
    state.withLock { $0.waiters[endpoint]?.count ?? 0 }
  }

  /// Takes a slot for a new connection to `endpoint`, waiting for one when there is none.
  private func acquire(_ endpoint: HTTP1Endpoint) async throws(NetworkError) {
    let oldest = state.withLock { state -> Idle? in
      guard state.open[endpoint, default: 0] >= limits.openPerEndpoint,
        state.idle[endpoint]?.isEmpty == false
      else { return nil }
      return state.idle[endpoint]?.removeFirst()
    }
    oldest?.transport.close()

    let id = state.withLock { state in
      defer { state.nextWaiterID += 1 }
      return state.nextWaiterID
    }
    let isGranted = await withTaskCancellationHandler {
      await withCheckedContinuation { continuation in
        enqueue(Waiter(id: id, continuation: continuation), for: endpoint)
      }
    } onCancel: {
      cancelWaiter(id, for: endpoint)
    }
    guard isGranted else { throw NetworkError(.cancelled, "cancelled while waiting to connect") }
  }

  /// Grants a slot at once when there is one, refuses a cancelled task, or queues the waiter.
  private func enqueue(_ waiter: Waiter, for endpoint: HTTP1Endpoint) {
    let answer = state.withLock { state -> Bool? in
      if Task.isCancelled { return false }
      if state.open[endpoint, default: 0] < limits.openPerEndpoint,
        state.waiters[endpoint] == nil
      {
        state.open[endpoint, default: 0] += 1
        return true
      }
      state.waiters[endpoint, default: []].append(waiter)
      return nil
    }
    if let answer { waiter.continuation.resume(returning: answer) }
  }

  private func cancelWaiter(_ id: Int, for endpoint: HTTP1Endpoint) {
    let waiter = state.withLock { state -> Waiter? in
      guard let index = state.waiters[endpoint]?.firstIndex(where: { $0.id == id }) else {
        return nil
      }
      let waiter = state.waiters[endpoint]?.remove(at: index)
      if state.waiters[endpoint]?.isEmpty == true { state.waiters[endpoint] = nil }
      return waiter
    }
    waiter?.continuation.resume(returning: false)
  }

  /// A connection closed: its slot goes to the first waiter, or is freed.
  private func release(_ endpoint: HTTP1Endpoint) {
    let next = state.withLock { state -> Waiter? in
      guard var waiting = state.waiters[endpoint], !waiting.isEmpty else {
        state.open[endpoint, default: 1] -= 1
        if state.open[endpoint] == 0 { state.open[endpoint] = nil }
        return nil
      }
      let next = waiting.removeFirst()
      state.waiters[endpoint] = waiting.isEmpty ? nil : waiting
      return next
    }
    next?.continuation.resume(returning: true)
  }
}

/// A pooled connection: gives its slot back to the pool the first time it is closed.
private final class PooledTransport: HTTP1Transport {
  private let transport: any HTTP1Transport
  private let isClosed = Atomic(false)
  private let onClose: @Sendable () -> Void

  init(_ transport: any HTTP1Transport, onClose: @escaping @Sendable () -> Void) {
    self.transport = transport
    self.onClose = onClose
  }

  var forwardProxy: ProxyServer? { transport.forwardProxy }

  func send(_ bytes: [UInt8]) async throws(NetworkError) {
    try await transport.send(bytes)
  }

  func receive() async throws(NetworkError) -> [UInt8]? {
    try await transport.receive()
  }

  func close() {
    transport.close()
    guard !isClosed.exchange(true, ordering: .acquiringAndReleasing) else { return }
    onClose()
  }
}
