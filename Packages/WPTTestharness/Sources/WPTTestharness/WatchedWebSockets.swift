import DOM
import ScriptEngineInterface

/// The page's WebSocket connections, made by the service the page's caller gives, and watched
/// so that the run knows how long its virtual clock should wait for them.
///
/// What happens on a connection goes straight to the engine, which queues a task for each
/// event, in order, as a timer already due. The clock must not move past one that is still to
/// come: while a connection opens or closes, an event is certain, so the run waits for it as it
/// does for a fetch's answer. On an open connection nothing may ever come, and only real time
/// tells, so the run waits `quietLimit` and then lets the clock move.
@MainActor
final class WatchedWebSockets: WebSocketConnecting {
  /// The real time the run waits for an event once every connection is open and quiet: since
  /// something last came or was sent on one. Long enough for a server on the same Mac to
  /// answer while many other tests and builds run (a limit of one second has failed, #4147);
  /// only a page that leaves a connection open and quiet with a timer still to fire, or with
  /// nothing left to run, pays it.
  static let quietLimit = Duration.seconds(3)

  /// The real time the run waits for its connections in all: longer than the 30 seconds Fetch
  /// gives a handshake. A dead server, or one that never stops sending, would otherwise hold
  /// the clock, and with it the harness's own timeout, for ever.
  static let waitLimit = Duration.seconds(60)

  private let webSockets: any WebSocketConnecting
  private let wallClock: (any PageWallClock)?

  /// Whether an event is certain to come on each connection that is not closed, by its number.
  /// The connections themselves are not kept: each keeps its `WebSocket`, and so the realm,
  /// which keeps this.
  private var isEventCertain: [Int: Bool] = [:]
  private var lastNumber = 0

  /// The real time the run has waited since something last came or was sent.
  private var quiet = Duration.zero
  /// The real time the run has waited for its connections in all.
  private var waited = Duration.zero

  private var waiting: CheckedContinuation<Bool, Never>?
  /// How many times the run has waited, so a deadline ends only its own wait.
  private var waits = 0

  /// Told how long the run waited, after the wait.
  var onWaited: (@MainActor (Duration) -> Void)?

  /// Told each time something happens on a connection, once the engine has queued its task.
  var onEvent: (@MainActor () -> Void)?

  init(webSockets: any WebSocketConnecting, wallClock: (any PageWallClock)? = nil) {
    self.webSockets = webSockets
    self.wallClock = wallClock
  }

  /// Now, on the clock the waits are timed on: the one a test gives, else the real one.
  var now: ContinuousClock.Instant { wallClock?.now ?? .now }

  /// Whether a connection is open, or opening or closing.
  var isBusy: Bool { !isEventCertain.isEmpty }

  func connect(
    _ request: WebSocketRequest, document: NodeID, in tree: DOMTree,
    client: any WebSocketClient
  ) -> any WebSocketConnection {
    lastNumber += 1
    isEventCertain[lastNumber] = true
    quiet = .zero
    let socket = WatchedWebSocket(number: lastNumber, client: client, webSockets: self)
    socket.follow(webSockets.connect(request, document: document, in: tree, client: socket))
    return socket
  }

  /// Something was sent on connection `number`, or its close has started, when an event is
  /// certain to come.
  func sent(on number: Int, isEventCertain: Bool) {
    guard self.isEventCertain[number] != nil else { return }
    quiet = .zero
    if isEventCertain { self.isEventCertain[number] = true }
  }

  /// Connection `number` is established.
  func opened(_ number: Int) {
    isEventCertain[number] = false
  }

  /// Connection `number` is closed.
  func closed(_ number: Int) {
    isEventCertain[number] = nil
  }

  /// Something happened on a connection, and the engine has queued its task.
  func eventCame() {
    quiet = .zero
    endWait(hasEvent: true)
    onEvent?()
  }

  /// Waits for something to happen on a connection, until `deadline` when one is given, and no
  /// longer than the limits allow. False when nothing did.
  func waitForEvent(until deadline: ContinuousClock.Instant?) async -> Bool {
    let limit = timeLeft
    guard limit > .zero else {
      // Still lets what has come reach the engine before the clock moves.
      await Task.yield()
      return false
    }
    let start = now
    let end = min(start + limit, deadline ?? start + limit)
    waits += 1
    var sleeper: Task<Void, Never>?
    let hasEvent = await withCheckedContinuation { continuation in
      waiting = continuation
      sleeper = sleep(until: end, wait: waits)
    }
    sleeper?.cancel()
    let duration = now - start
    waited += duration
    if !hasEvent { quiet += duration }
    onWaited?(duration)
    return hasEvent
  }

  /// How much longer the run may wait as things are.
  private var timeLeft: Duration {
    let left = Self.waitLimit - waited
    return isEventCertain.values.contains(true) ? left : min(left, Self.quietLimit - quiet)
  }

  /// Ends wait number `wait` at `end`, unless an event ended it first.
  private func sleep(until end: ContinuousClock.Instant, wait: Int) -> Task<Void, Never>? {
    let endThisWait: @MainActor () -> Void = { [weak self] in
      guard let self, waits == wait else { return }
      endWait(hasEvent: false)
    }
    if let wallClock {
      wallClock.run(at: end, endThisWait)
      return nil
    }
    return Task { @MainActor in
      guard (try? await Task.sleep(until: end, clock: .continuous)) != nil else { return }
      endThisWait()
    }
  }

  private func endWait(hasEvent: Bool) {
    waiting?.resume(returning: hasEvent)
    waiting = nil
  }
}
